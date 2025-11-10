;; Emergency Preparedness Hub Smart Contract
;; Decentralized disaster preparedness and community resilience platform

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-insufficient-capacity (err u105))
(define-constant err-expired (err u106))

;; Risk levels
(define-constant risk-minimal u1)
(define-constant risk-low u2)
(define-constant risk-moderate u3)
(define-constant risk-high u4)
(define-constant risk-critical u5)

;; Alert types
(define-constant alert-warning u1)
(define-constant alert-evacuation u2)
(define-constant alert-shelter-in-place u3)
(define-constant alert-all-clear u4)

;; Supply categories
(define-constant supply-food u1)
(define-constant supply-water u2)
(define-constant supply-medical u3)
(define-constant supply-shelter u4)
(define-constant supply-communication u5)

;; Data Variables
(define-data-var community-count uint u0)
(define-data-var supply-count uint u0)
(define-data-var evacuation-plan-count uint u0)
(define-data-var volunteer-count uint u0)
(define-data-var alert-count uint u0)
(define-data-var drill-count uint u0)

;; Data Maps

;; Communities registry
(define-map communities
  { community-id: uint }
  {
    coordinator: principal,
    name: (string-ascii 100),
    risk-profile: (string-ascii 300),
    population: uint,
    vulnerabilities: (string-ascii 300),
    current-risk-level: uint,
    last-drill-date: uint,
    total-drills: uint,
    is-active: bool,
    registered-at: uint
  }
)

;; Community lookup by coordinator
(define-map community-lookup
  { coordinator: principal }
  { community-id: uint }
)

;; Emergency supplies
(define-map supplies
  { supply-id: uint }
  {
    community-id: uint,
    category: uint,
    description: (string-ascii 200),
    location: (string-ascii 200),
    quantity: uint,
    expiration-date: uint,
    added-by: principal,
    added-at: uint,
    is-available: bool
  }
)

;; Supply index by community
(define-map community-supplies
  { community-id: uint, index: uint }
  { supply-id: uint }
)

(define-map community-supply-count
  { community-id: uint }
  { count: uint }
)

;; Evacuation plans
(define-map evacuation-plans
  { plan-id: uint }
  {
    community-id: uint,
    plan-name: (string-ascii 100),
    route-description: (string-ascii 500),
    shelter-locations: (string-ascii 300),
    estimated-capacity: uint,
    special-needs-accommodations: (string-ascii 300),
    transportation-details: (string-ascii 300),
    last-tested: uint,
    is-active: bool,
    created-at: uint
  }
)

;; Volunteers
(define-map volunteers
  { volunteer-id: uint }
  {
    wallet: principal,
    name: (string-ascii 100),
    community-id: uint,
    skills: (string-ascii 300),
    certifications: (string-ascii 300),
    availability: bool,
    total-hours: uint,
    assignments-completed: uint,
    registered-at: uint
  }
)

;; Volunteer lookup
(define-map volunteer-lookup
  { wallet: principal }
  { volunteer-id: uint }
)

;; Emergency alerts
(define-map alerts
  { alert-id: uint }
  {
    community-id: uint,
    alert-type: uint,
    message: (string-ascii 500),
    severity: uint,
    issued-by: principal,
    issued-at: uint,
    expiry-time: uint,
    acknowledgments: uint,
    is-active: bool
  }
)

;; Alert acknowledgments
(define-map alert-acknowledgments
  { alert-id: uint, resident: principal }
  { acknowledged-at: uint, status: (string-ascii 100) }
)

;; Emergency drills
(define-map drills
  { drill-id: uint }
  {
    community-id: uint,
    drill-type: (string-ascii 100),
    description: (string-ascii 300),
    participants: uint,
    duration-minutes: uint,
    lessons-learned: (string-ascii 500),
    conducted-by: principal,
    conducted-at: uint
  }
)

;; Private Functions

(define-private (is-supply-expired (expiration-date uint))
  (< expiration-date burn-block-height)
)

;; Public Functions

;; Register a community
(define-public (register-community
    (name (string-ascii 100))
    (risk-profile (string-ascii 300))
    (population uint)
    (vulnerabilities (string-ascii 300)))
  (let
    (
      (new-community-id (+ (var-get community-count) u1))
    )
    (asserts! (is-none (map-get? community-lookup { coordinator: tx-sender })) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-input)
    (map-set communities
      { community-id: new-community-id }
      {
        coordinator: tx-sender,
        name: name,
        risk-profile: risk-profile,
        population: population,
        vulnerabilities: vulnerabilities,
        current-risk-level: risk-low,
        last-drill-date: u0,
        total-drills: u0,
        is-active: true,
        registered-at: burn-block-height
      }
    )
    (map-set community-lookup
      { coordinator: tx-sender }
      { community-id: new-community-id }
    )
    (var-set community-count new-community-id)
    (ok new-community-id)
  )
)

;; Register emergency supply
(define-public (register-supply
    (community-id uint)
    (category uint)
    (description (string-ascii 200))
    (location (string-ascii 200))
    (quantity uint)
    (expiration-date uint))
  (let
    (
      (community (unwrap! (map-get? communities { community-id: community-id }) err-not-found))
      (new-supply-id (+ (var-get supply-count) u1))
      (supply-index (default-to { count: u0 } (map-get? community-supply-count { community-id: community-id })))
    )
    (asserts! (<= category supply-communication) err-invalid-input)
    (map-set supplies
      { supply-id: new-supply-id }
      {
        community-id: community-id,
        category: category,
        description: description,
        location: location,
        quantity: quantity,
        expiration-date: expiration-date,
        added-by: tx-sender,
        added-at: burn-block-height,
        is-available: true
      }
    )
    (map-set community-supplies
      { community-id: community-id, index: (get count supply-index) }
      { supply-id: new-supply-id }
    )
    (map-set community-supply-count
      { community-id: community-id }
      { count: (+ (get count supply-index) u1) }
    )
    (var-set supply-count new-supply-id)
    (ok new-supply-id)
  )
)

;; Create evacuation plan
(define-public (create-evacuation-plan
    (community-id uint)
    (plan-name (string-ascii 100))
    (route-description (string-ascii 500))
    (shelter-locations (string-ascii 300))
    (estimated-capacity uint)
    (special-needs-accommodations (string-ascii 300))
    (transportation-details (string-ascii 300)))
  (let
    (
      (community (unwrap! (map-get? communities { community-id: community-id }) err-not-found))
      (new-plan-id (+ (var-get evacuation-plan-count) u1))
    )
    (asserts! (is-eq (get coordinator community) tx-sender) err-unauthorized)
    (map-set evacuation-plans
      { plan-id: new-plan-id }
      {
        community-id: community-id,
        plan-name: plan-name,
        route-description: route-description,
        shelter-locations: shelter-locations,
        estimated-capacity: estimated-capacity,
        special-needs-accommodations: special-needs-accommodations,
        transportation-details: transportation-details,
        last-tested: u0,
        is-active: true,
        created-at: burn-block-height
      }
    )
    (var-set evacuation-plan-count new-plan-id)
    (ok new-plan-id)
  )
)

;; Register volunteer
(define-public (register-volunteer
    (name (string-ascii 100))
    (community-id uint)
    (skills (string-ascii 300))
    (certifications (string-ascii 300)))
  (let
    (
      (community (unwrap! (map-get? communities { community-id: community-id }) err-not-found))
      (new-volunteer-id (+ (var-get volunteer-count) u1))
    )
    (asserts! (is-none (map-get? volunteer-lookup { wallet: tx-sender })) err-already-exists)
    (map-set volunteers
      { volunteer-id: new-volunteer-id }
      {
        wallet: tx-sender,
        name: name,
        community-id: community-id,
        skills: skills,
        certifications: certifications,
        availability: true,
        total-hours: u0,
        assignments-completed: u0,
        registered-at: burn-block-height
      }
    )
    (map-set volunteer-lookup
      { wallet: tx-sender }
      { volunteer-id: new-volunteer-id }
    )
    (var-set volunteer-count new-volunteer-id)
    (ok new-volunteer-id)
  )
)

;; Issue emergency alert
(define-public (issue-alert
    (community-id uint)
    (alert-type uint)
    (message (string-ascii 500))
    (severity uint)
    (expiry-time uint))
  (let
    (
      (community (unwrap! (map-get? communities { community-id: community-id }) err-not-found))
      (new-alert-id (+ (var-get alert-count) u1))
    )
    (asserts! (is-eq (get coordinator community) tx-sender) err-unauthorized)
    (asserts! (<= alert-type alert-all-clear) err-invalid-input)
    (asserts! (<= severity risk-critical) err-invalid-input)
    (map-set alerts
      { alert-id: new-alert-id }
      {
        community-id: community-id,
        alert-type: alert-type,
        message: message,
        severity: severity,
        issued-by: tx-sender,
        issued-at: burn-block-height,
        expiry-time: expiry-time,
        acknowledgments: u0,
        is-active: true
      }
    )
    (var-set alert-count new-alert-id)
    (ok new-alert-id)
  )
)

;; Acknowledge alert
(define-public (acknowledge-alert
    (alert-id uint)
    (status (string-ascii 100)))
  (let
    (
      (alert (unwrap! (map-get? alerts { alert-id: alert-id }) err-not-found))
    )
    (asserts! (get is-active alert) err-expired)
    (map-set alert-acknowledgments
      { alert-id: alert-id, resident: tx-sender }
      {
        acknowledged-at: burn-block-height,
        status: status
      }
    )
    (map-set alerts
      { alert-id: alert-id }
      (merge alert { acknowledgments: (+ (get acknowledgments alert) u1) })
    )
    (ok true)
  )
)

;; Update community risk level
(define-public (update-risk-level
    (community-id uint)
    (new-risk-level uint))
  (let
    (
      (community (unwrap! (map-get? communities { community-id: community-id }) err-not-found))
    )
    (asserts! (is-eq (get coordinator community) tx-sender) err-unauthorized)
    (asserts! (<= new-risk-level risk-critical) err-invalid-input)
    (map-set communities
      { community-id: community-id }
      (merge community { current-risk-level: new-risk-level })
    )
    (ok true)
  )
)

;; Conduct drill
(define-public (conduct-drill
    (community-id uint)
    (drill-type (string-ascii 100))
    (description (string-ascii 300))
    (participants uint)
    (duration-minutes uint)
    (lessons-learned (string-ascii 500)))
  (let
    (
      (community (unwrap! (map-get? communities { community-id: community-id }) err-not-found))
      (new-drill-id (+ (var-get drill-count) u1))
    )
    (asserts! (is-eq (get coordinator community) tx-sender) err-unauthorized)
    (map-set drills
      { drill-id: new-drill-id }
      {
        community-id: community-id,
        drill-type: drill-type,
        description: description,
        participants: participants,
        duration-minutes: duration-minutes,
        lessons-learned: lessons-learned,
        conducted-by: tx-sender,
        conducted-at: burn-block-height
      }
    )
    (map-set communities
      { community-id: community-id }
      (merge community {
        last-drill-date: burn-block-height,
        total-drills: (+ (get total-drills community) u1)
      })
    )
    (var-set drill-count new-drill-id)
    (ok new-drill-id)
  )
)

;; Update volunteer availability
(define-public (update-volunteer-availability (availability bool))
  (let
    (
      (volunteer-data (unwrap! (map-get? volunteer-lookup { wallet: tx-sender }) err-not-found))
      (volunteer (unwrap! (map-get? volunteers { volunteer-id: (get volunteer-id volunteer-data) }) err-not-found))
    )
    (map-set volunteers
      { volunteer-id: (get volunteer-id volunteer-data) }
      (merge volunteer { availability: availability })
    )
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-community-info (community-id uint))
  (map-get? communities { community-id: community-id })
)

(define-read-only (get-supply-info (supply-id uint))
  (map-get? supplies { supply-id: supply-id })
)

(define-read-only (get-evacuation-plan (plan-id uint))
  (map-get? evacuation-plans { plan-id: plan-id })
)

(define-read-only (get-volunteer-info (volunteer-id uint))
  (map-get? volunteers { volunteer-id: volunteer-id })
)

(define-read-only (get-alert-info (alert-id uint))
  (map-get? alerts { alert-id: alert-id })
)

(define-read-only (get-drill-info (drill-id uint))
  (map-get? drills { drill-id: drill-id })
)

(define-read-only (get-community-count)
  (var-get community-count)
)

(define-read-only (get-supply-count)
  (var-get supply-count)
)

(define-read-only (get-alert-acknowledgment (alert-id uint) (resident principal))
  (map-get? alert-acknowledgments { alert-id: alert-id, resident: resident })
)

(define-read-only (get-community-id-by-coordinator (coordinator principal))
  (map-get? community-lookup { coordinator: coordinator })
)

(define-read-only (get-volunteer-id-by-wallet (wallet principal))
  (map-get? volunteer-lookup { wallet: wallet })
)

