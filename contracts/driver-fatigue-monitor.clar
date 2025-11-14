;; Transit Bus Driver Fatigue Management Program
;; Monitor shift lengths, enforce rest requirements, prevent drowsy driving

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-shift-active (err u103))
(define-constant err-no-active-shift (err u104))
(define-constant err-insufficient-rest (err u105))
(define-constant err-max-hours-exceeded (err u106))
(define-constant err-invalid-status (err u107))
(define-constant err-unauthorized (err u108))
(define-constant err-invalid-time (err u109))

;; Hours of Service Limits (in seconds)
(define-constant seconds-per-hour u3600)
(define-constant max-daily-hours u43200)        ;; 12 hours
(define-constant min-rest-period u28800)        ;; 8 hours
(define-constant max-weekly-hours u226800)      ;; 63 hours (7 days)
(define-constant break-requirement u1800)        ;; 30 minutes break for shifts > 8 hours
(define-constant weekly-period u604800)         ;; 7 days in seconds

;; Data Variables
(define-data-var driver-counter uint u0)
(define-data-var shift-counter uint u0)

;; Data Maps
(define-map drivers
  { driver-id: (string-ascii 20) }
  {
    name: (string-ascii 100),
    license-number: (string-ascii 30),
    registration-date: uint,
    status: (string-ascii 20),
    total-shifts: uint,
    total-violations: uint,
    registered-by: principal
  }
)

(define-map shifts
  { shift-id: uint }
  {
    driver-id: (string-ascii 20),
    start-time: uint,
    end-time: (optional uint),
    duration: uint,
    break-time: uint,
    status: (string-ascii 20),
    route-id: (string-ascii 50),
    vehicle-id: (string-ascii 30)
  }
)

(define-map active-shifts
  { driver-id: (string-ascii 20) }
  { shift-id: uint, start-time: uint }
)

(define-map last-shift-end
  { driver-id: (string-ascii 20) }
  { end-time: uint }
)

(define-map weekly-hours
  { driver-id: (string-ascii 20), week-start: uint }
  { total-hours: uint, shift-count: uint }
)

(define-map fatigue-alerts
  { alert-id: uint }
  {
    driver-id: (string-ascii 20),
    alert-type: (string-ascii 30),
    severity: (string-ascii 20),
    alert-time: uint,
    description: (string-ascii 200),
    resolved: bool
  }
)

(define-map alert-counter
  { driver-id: (string-ascii 20) }
  { count: uint }
)

(define-map authorized-dispatchers
  { dispatcher: principal }
  { active: bool, name: (string-ascii 100) }
)

;; Private Functions

(define-private (is-authorized)
  (or
    (is-eq tx-sender contract-owner)
    (default-to false (get active (map-get? authorized-dispatchers { dispatcher: tx-sender })))
  )
)

(define-private (get-week-start (timestamp uint))
  (- timestamp (mod timestamp weekly-period))
)

(define-private (calculate-fatigue-level (hours uint))
  (if (>= hours u39600) ;; 11+ hours
    "critical"
    (if (>= hours u36000) ;; 10-11 hours
      "high"
      (if (>= hours u32400) ;; 9-10 hours
        "moderate"
        "low"
      )
    )
  )
)

;; Public Functions

;; Register driver
(define-public (register-driver
  (driver-id (string-ascii 20))
  (name (string-ascii 100))
  (license-number (string-ascii 30)))
  (let
    (
      (current-time (unwrap! (get-block-info? time (- block-height u1)) err-invalid-time))
    )
    (asserts! (is-authorized) err-unauthorized)
    (asserts! (is-none (map-get? drivers { driver-id: driver-id })) err-already-exists)
    
    (map-set drivers
      { driver-id: driver-id }
      {
        name: name,
        license-number: license-number,
        registration-date: current-time,
        status: "active",
        total-shifts: u0,
        total-violations: u0,
        registered-by: tx-sender
      }
    )
    (var-set driver-counter (+ (var-get driver-counter) u1))
    (ok true)
  )
)

;; Start shift
(define-public (start-shift
  (driver-id (string-ascii 20))
  (route-id (string-ascii 50))
  (vehicle-id (string-ascii 30)))
  (let
    (
      (driver (unwrap! (map-get? drivers { driver-id: driver-id }) err-not-found))
      (current-time (unwrap! (get-block-info? time (- block-height u1)) err-invalid-time))
      (new-shift-id (+ (var-get shift-counter) u1))
      (last-end (map-get? last-shift-end { driver-id: driver-id }))
    )
    (asserts! (is-authorized) err-unauthorized)
    (asserts! (is-none (map-get? active-shifts { driver-id: driver-id })) err-shift-active)
    (asserts! (is-eq (get status driver) "active") err-invalid-status)
    
    ;; Check rest period if there was a previous shift
    (match last-end
      end-record
        (let ((rest-duration (- current-time (get end-time end-record))))
          (asserts! (>= rest-duration min-rest-period) err-insufficient-rest)
          true
        )
      true
    )
    
    (map-set shifts
      { shift-id: new-shift-id }
      {
        driver-id: driver-id,
        start-time: current-time,
        end-time: none,
        duration: u0,
        break-time: u0,
        status: "active",
        route-id: route-id,
        vehicle-id: vehicle-id
      }
    )
    
    (map-set active-shifts
      { driver-id: driver-id }
      { shift-id: new-shift-id, start-time: current-time }
    )
    
    (var-set shift-counter new-shift-id)
    (ok new-shift-id)
  )
)

;; End shift
(define-public (end-shift (driver-id (string-ascii 20)))
  (let
    (
      (active (unwrap! (map-get? active-shifts { driver-id: driver-id }) err-no-active-shift))
      (shift-id (get shift-id active))
      (shift (unwrap! (map-get? shifts { shift-id: shift-id }) err-not-found))
      (driver (unwrap! (map-get? drivers { driver-id: driver-id }) err-not-found))
      (current-time (unwrap! (get-block-info? time (- block-height u1)) err-invalid-time))
      (shift-duration (- current-time (get start-time shift)))
      (week-start (get-week-start current-time))
      (weekly-data (default-to { total-hours: u0, shift-count: u0 }
        (map-get? weekly-hours { driver-id: driver-id, week-start: week-start })))
    )
    (asserts! (is-authorized) err-unauthorized)
    
    ;; Update shift record
    (map-set shifts
      { shift-id: shift-id }
      (merge shift {
        end-time: (some current-time),
        duration: shift-duration,
        status: "completed"
      })
    )
    
    ;; Update weekly hours
    (map-set weekly-hours
      { driver-id: driver-id, week-start: week-start }
      {
        total-hours: (+ (get total-hours weekly-data) shift-duration),
        shift-count: (+ (get shift-count weekly-data) u1)
      }
    )
    
    ;; Update driver record
    (map-set drivers
      { driver-id: driver-id }
      (merge driver { total-shifts: (+ (get total-shifts driver) u1) })
    )
    
    ;; Record last shift end
    (map-set last-shift-end
      { driver-id: driver-id }
      { end-time: current-time }
    )
    
    ;; Remove active shift
    (map-delete active-shifts { driver-id: driver-id })
    
    (ok shift-duration)
  )
)

;; Record break during shift
(define-public (record-break
  (driver-id (string-ascii 20))
  (break-duration uint))
  (let
    (
      (active (unwrap! (map-get? active-shifts { driver-id: driver-id }) err-no-active-shift))
      (shift-id (get shift-id active))
      (shift (unwrap! (map-get? shifts { shift-id: shift-id }) err-not-found))
    )
    (asserts! (is-authorized) err-unauthorized)
    
    (map-set shifts
      { shift-id: shift-id }
      (merge shift { break-time: (+ (get break-time shift) break-duration) })
    )
    (ok true)
  )
)

;; Create fatigue alert
(define-public (create-alert
  (driver-id (string-ascii 20))
  (alert-type (string-ascii 30))
  (severity (string-ascii 20))
  (description (string-ascii 200)))
  (let
    (
      (current-time (unwrap! (get-block-info? time (- block-height u1)) err-invalid-time))
      (alert-count (default-to u0 (get count (map-get? alert-counter { driver-id: driver-id }))))
      (new-alert-id (+ alert-count u1))
    )
    (asserts! (is-authorized) err-unauthorized)
    
    (map-set fatigue-alerts
      { alert-id: new-alert-id }
      {
        driver-id: driver-id,
        alert-type: alert-type,
        severity: severity,
        alert-time: current-time,
        description: description,
        resolved: false
      }
    )
    
    (map-set alert-counter
      { driver-id: driver-id }
      { count: new-alert-id }
    )
    (ok new-alert-id)
  )
)

;; Add authorized dispatcher
(define-public (add-dispatcher (dispatcher principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-dispatchers { dispatcher: dispatcher } { active: true, name: name }))
  )
)

;; Update driver status
(define-public (update-driver-status
  (driver-id (string-ascii 20))
  (new-status (string-ascii 20)))
  (let
    (
      (driver (unwrap! (map-get? drivers { driver-id: driver-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set drivers
      { driver-id: driver-id }
      (merge driver { status: new-status })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get driver details
(define-read-only (get-driver (driver-id (string-ascii 20)))
  (map-get? drivers { driver-id: driver-id })
)

;; Get shift details
(define-read-only (get-shift (shift-id uint))
  (map-get? shifts { shift-id: shift-id })
)

;; Get active shift
(define-read-only (get-active-shift (driver-id (string-ascii 20)))
  (map-get? active-shifts { driver-id: driver-id })
)

;; Get weekly hours
(define-read-only (get-weekly-hours (driver-id (string-ascii 20)) (week-start uint))
  (map-get? weekly-hours { driver-id: driver-id, week-start: week-start })
)

;; Get current fatigue level
(define-read-only (get-fatigue-level (driver-id (string-ascii 20)))
  (let
    (
      (current-time (unwrap! (get-block-info? time (- block-height u1)) err-invalid-time))
      (week-start (get-week-start current-time))
      (weekly-data (map-get? weekly-hours { driver-id: driver-id, week-start: week-start }))
    )
    (match weekly-data
      data (ok (calculate-fatigue-level (get total-hours data)))
      (ok "low")
    )
  )
)

;; Get alert details
(define-read-only (get-alert (alert-id uint))
  (map-get? fatigue-alerts { alert-id: alert-id })
)

;; Get total drivers
(define-read-only (get-total-drivers)
  (ok (var-get driver-counter))
)

;; Get total shifts
(define-read-only (get-total-shifts)
  (ok (var-get shift-counter))
)

;; Check rest compliance
(define-read-only (check-rest-compliance (driver-id (string-ascii 20)))
  (let
    (
      (current-time (unwrap! (get-block-info? time (- block-height u1)) err-invalid-time))
      (last-end (map-get? last-shift-end { driver-id: driver-id }))
    )
    (match last-end
      end-record
        (let ((rest-duration (- current-time (get end-time end-record))))
          (ok (>= rest-duration min-rest-period))
        )
      (ok true)
    )
  )
)


;; title: driver-fatigue-monitor
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

