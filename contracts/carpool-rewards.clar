;; Carpool Incentive System - Token-Powered Ride Sharing Rewards
;; This contract manages a decentralized carpool reward system where users earn tokens for sharing rides

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-ride-full (err u105))
(define-constant err-already-joined (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-invalid-input (err u108))
(define-constant err-ride-not-open (err u109))
(define-constant err-cannot-join-own-ride (err u110))

;; Token configuration
(define-constant base-driver-reward u1000)
(define-constant base-passenger-reward u500)
(define-constant bonus-multiplier u150) ;; 150% for frequent users
(define-constant frequent-user-threshold u10)

;; Data Variables
(define-data-var ride-counter uint u0)
(define-data-var total-rides-completed uint u0)
(define-data-var total-tokens-distributed uint u0)
(define-data-var driver-reward-rate uint base-driver-reward)
(define-data-var passenger-reward-rate uint base-passenger-reward)
(define-data-var platform-active bool true)

;; Data Maps
(define-map users
  principal
  {
    registered: bool,
    total-rides: uint,
    completed-rides: uint,
    tokens-earned: uint,
    reputation-score: uint,
    is-driver: bool,
    total-distance: uint
  }
)

(define-map rides
  uint
  {
    driver: principal,
    origin: (string-ascii 100),
    destination: (string-ascii 100),
    departure-time: uint,
    max-passengers: uint,
    current-passengers: uint,
    status: (string-ascii 20),
    distance: uint,
    created-at: uint,
    completed-at: uint
  }
)

(define-map ride-passengers
  { ride-id: uint, passenger: principal }
  {
    joined-at: uint,
    rewarded: bool
  }
)

(define-map user-token-balance
  principal
  uint
)

(define-map ride-passenger-list
  uint
  (list 10 principal)
)

;; Read-only functions
(define-read-only (get-user-info (user principal))
  (ok (map-get? users user))
)

(define-read-only (get-ride-info (ride-id uint))
  (ok (map-get? rides ride-id))
)

(define-read-only (get-user-balance (user principal))
  (ok (default-to u0 (map-get? user-token-balance user)))
)

(define-read-only (get-ride-passengers (ride-id uint))
  (ok (default-to (list) (map-get? ride-passenger-list ride-id)))
)

(define-read-only (is-passenger-in-ride (ride-id uint) (passenger principal))
  (ok (is-some (map-get? ride-passengers { ride-id: ride-id, passenger: passenger })))
)

(define-read-only (get-platform-stats)
  (ok {
    total-rides: (var-get ride-counter),
    completed-rides: (var-get total-rides-completed),
    tokens-distributed: (var-get total-tokens-distributed),
    driver-reward: (var-get driver-reward-rate),
    passenger-reward: (var-get passenger-reward-rate),
    active: (var-get platform-active)
  })
)

(define-read-only (get-user-reputation (user principal))
  (let
    (
      (user-data (map-get? users user))
    )
    (ok (match user-data
      user-info (get reputation-score user-info)
      u0
    ))
  )
)

(define-read-only (calculate-user-reward (user principal) (base-reward uint))
  (let
    (
      (user-data (unwrap! (map-get? users user) u0))
      (completed (get completed-rides user-data))
    )
    (if (>= completed frequent-user-threshold)
      (/ (* base-reward bonus-multiplier) u100)
      base-reward
    )
  )
)

;; Public functions
(define-public (register-user (is-driver bool))
  (let
    (
      (user tx-sender)
    )
    (asserts! (var-get platform-active) err-invalid-status)
    (asserts! (is-none (map-get? users user)) err-already-exists)
    (map-set users user {
      registered: true,
      total-rides: u0,
      completed-rides: u0,
      tokens-earned: u0,
      reputation-score: u100,
      is-driver: is-driver,
      total-distance: u0
    })
    (map-set user-token-balance user u0)
    (ok true)
  )
)

(define-public (create-ride (origin (string-ascii 100)) (destination (string-ascii 100)) (departure-time uint) (max-passengers uint) (distance uint))
  (let
    (
      (driver tx-sender)
      (new-ride-id (+ (var-get ride-counter) u1))
    )
    (asserts! (var-get platform-active) err-invalid-status)
    (asserts! (is-some (map-get? users driver)) err-not-found)
    (asserts! (> max-passengers u0) err-invalid-input)
    (asserts! (<= max-passengers u10) err-invalid-input)
    (asserts! (> distance u0) err-invalid-input)
    (asserts! (> departure-time stacks-block-height) err-invalid-input)
    
    (map-set rides new-ride-id {
      driver: driver,
      origin: origin,
      destination: destination,
      departure-time: departure-time,
      max-passengers: max-passengers,
      current-passengers: u0,
      status: "open",
      distance: distance,
      created-at: stacks-block-height,
      completed-at: u0
    })
    
    (map-set ride-passenger-list new-ride-id (list))
    (var-set ride-counter new-ride-id)
    
    (let
      (
        (user-data (unwrap! (map-get? users driver) err-not-found))
      )
      (map-set users driver (merge user-data {
        total-rides: (+ (get total-rides user-data) u1)
      }))
    )
    
    (ok new-ride-id)
  )
)

(define-public (join-ride (ride-id uint))
  (let
    (
      (passenger tx-sender)
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
      (passenger-list (default-to (list) (map-get? ride-passenger-list ride-id)))
    )
    (asserts! (var-get platform-active) err-invalid-status)
    (asserts! (is-some (map-get? users passenger)) err-not-found)
    (asserts! (is-eq (get status ride-data) "open") err-ride-not-open)
    (asserts! (not (is-eq passenger (get driver ride-data))) err-cannot-join-own-ride)
    (asserts! (< (get current-passengers ride-data) (get max-passengers ride-data)) err-ride-full)
    (asserts! (is-none (map-get? ride-passengers { ride-id: ride-id, passenger: passenger })) err-already-joined)
    
    (map-set ride-passengers
      { ride-id: ride-id, passenger: passenger }
      {
        joined-at: stacks-block-height,
        rewarded: false
      }
    )
    
    (map-set ride-passenger-list ride-id (unwrap! (as-max-len? (append passenger-list passenger) u10) err-ride-full))
    
    (map-set rides ride-id (merge ride-data {
      current-passengers: (+ (get current-passengers ride-data) u1)
    }))
    
    (let
      (
        (user-data (unwrap! (map-get? users passenger) err-not-found))
      )
      (map-set users passenger (merge user-data {
        total-rides: (+ (get total-rides user-data) u1)
      }))
    )
    
    (ok true)
  )
)

(define-public (complete-ride (ride-id uint))
  (let
    (
      (driver tx-sender)
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
    )
    (asserts! (var-get platform-active) err-invalid-status)
    (asserts! (is-eq driver (get driver ride-data)) err-unauthorized)
    (asserts! (is-eq (get status ride-data) "open") err-invalid-status)
    
    (map-set rides ride-id (merge ride-data {
      status: "completed",
      completed-at: stacks-block-height
    }))
    
    (var-set total-rides-completed (+ (var-get total-rides-completed) u1))
    
    (try! (distribute-rewards ride-id))
    
    (ok true)
  )
)

(define-private (distribute-rewards (ride-id uint))
  (let
    (
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
      (driver (get driver ride-data))
      (passenger-list (default-to (list) (map-get? ride-passenger-list ride-id)))
    )
    (try! (reward-driver driver))
    (reward-passengers ride-id passenger-list)
    (ok true)
  )
)

(define-private (reward-driver (driver principal))
  (let
    (
      (driver-data (unwrap! (map-get? users driver) err-not-found))
      (current-balance (default-to u0 (map-get? user-token-balance driver)))
      (reward (calculate-user-reward driver (var-get driver-reward-rate)))
    )
    (map-set user-token-balance driver (+ current-balance reward))
    (map-set users driver (merge driver-data {
      completed-rides: (+ (get completed-rides driver-data) u1),
      tokens-earned: (+ (get tokens-earned driver-data) reward),
      reputation-score: (+ (get reputation-score driver-data) u10),
      total-distance: (+ (get total-distance driver-data) u1)
    }))
    (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) reward))
    (ok true)
  )
)

(define-private (reward-passengers (ride-id uint) (passengers (list 10 principal)))
  (map reward-single-passenger passengers)
)

(define-private (reward-single-passenger (passenger principal))
  (let
    (
      (passenger-data (default-to
        {
          registered: false,
          total-rides: u0,
          completed-rides: u0,
          tokens-earned: u0,
          reputation-score: u0,
          is-driver: false,
          total-distance: u0
        }
        (map-get? users passenger)
      ))
      (current-balance (default-to u0 (map-get? user-token-balance passenger)))
      (reward (calculate-user-reward passenger (var-get passenger-reward-rate)))
    )
    (map-set user-token-balance passenger (+ current-balance reward))
    (map-set users passenger (merge passenger-data {
      completed-rides: (+ (get completed-rides passenger-data) u1),
      tokens-earned: (+ (get tokens-earned passenger-data) reward),
      reputation-score: (+ (get reputation-score passenger-data) u5)
    }))
    (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) reward))
    true
  )
)

(define-public (cancel-ride (ride-id uint))
  (let
    (
      (driver tx-sender)
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
    )
    (asserts! (is-eq driver (get driver ride-data)) err-unauthorized)
    (asserts! (is-eq (get status ride-data) "open") err-invalid-status)
    
    (map-set rides ride-id (merge ride-data {
      status: "cancelled"
    }))
    
    (ok true)
  )
)

(define-public (leave-ride (ride-id uint))
  (let
    (
      (passenger tx-sender)
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
      (passenger-record (unwrap! (map-get? ride-passengers { ride-id: ride-id, passenger: passenger }) err-not-found))
    )
    (asserts! (is-eq (get status ride-data) "open") err-invalid-status)
    (asserts! (not (get rewarded passenger-record)) err-invalid-status)
    
    (map-delete ride-passengers { ride-id: ride-id, passenger: passenger })
    
    (map-set rides ride-id (merge ride-data {
      current-passengers: (- (get current-passengers ride-data) u1)
    }))
    
    (ok true)
  )
)

;; Admin functions
(define-public (update-driver-reward-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-rate u0) err-invalid-input)
    (var-set driver-reward-rate new-rate)
    (ok true)
  )
)

(define-public (update-passenger-reward-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-rate u0) err-invalid-input)
    (var-set passenger-reward-rate new-rate)
    (ok true)
  )
)

(define-public (toggle-platform-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-active (not (var-get platform-active)))
    (ok (var-get platform-active))
  )
)

(define-public (adjust-user-reputation (user principal) (adjustment int))
  (let
    (
      (user-data (unwrap! (map-get? users user) err-not-found))
      (current-reputation (get reputation-score user-data))
      (new-reputation (if (> adjustment 0)
        (+ current-reputation (to-uint adjustment))
        (if (> current-reputation (to-uint (* adjustment -1)))
          (- current-reputation (to-uint (* adjustment -1)))
          u0
        )
      ))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set users user (merge user-data {
      reputation-score: new-reputation
    }))
    (ok new-reputation)
  )
)

;; title: carpool-rewards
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

