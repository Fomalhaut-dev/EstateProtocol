;; title: EstateProtocol
;; version: 1.0.0
;; summary: Resident ownership democracy contract for community regulation and neighborhood coordination
;; description: Enables tokenized occupant voting and collective association asset management
;;              for resident-owned communities with democratic governance.

;; traits
;;

;; token definitions
;; Resident voting tokens (SIP-010 fungible token)
(define-fungible-token resident-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-resident (err u101))
(define-constant err-already-resident (err u102))
(define-constant err-insufficient-votes (err u103))
(define-constant err-proposal-not-found (err u104))
(define-constant err-proposal-expired (err u105))
(define-constant err-proposal-concluded (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-transfer-failed (err u109))
(define-constant err-not-enough-tokens (err u110))

;; Voting parameters
(define-constant voting-period u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant quorum-percentage u30) ;; 30% of residents must vote
(define-constant approval-threshold u51) ;; 51% approval needed

;; data vars
;;
(define-data-var total-residents uint u0)
(define-data-var proposal-nonce uint u0)
(define-data-var association-treasury uint u0)

;; data maps
;;
;; Track resident membership and voting power
(define-map residents
  principal
  {
    active: bool,
    voting-power: uint,
    joined-at: uint,
    unit-identifier: (string-ascii 50)
  }
)

;; Governance proposals
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-utf8 100),
    description: (string-utf8 500),
    proposal-type: (string-ascii 20),
    start-block: uint,
    end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    executed: bool,
    target-amount: uint
  }
)

;; Track individual votes on proposals
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voting-power: uint }
)

;; Association assets and resources
(define-map community-assets
  (string-ascii 50)
  {
    asset-type: (string-ascii 30),
    description: (string-utf8 200),
    value: uint,
    manager: principal
  }
)

;; public functions
;;

;; Register a new resident with voting rights
(define-public (register-resident (resident principal) (unit-id (string-ascii 50)) (initial-voting-power uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? residents resident)) err-already-resident)
    (asserts! (> initial-voting-power u0) err-invalid-amount)

    (map-set residents resident {
      active: true,
      voting-power: initial-voting-power,
      joined-at: burn-block-height,
      unit-identifier: unit-id
    })

    (var-set total-residents (+ (var-get total-residents) u1))
    (try! (ft-mint? resident-token initial-voting-power resident))
    (ok true)
  )
)

;; Remove or deactivate a resident
(define-public (deactivate-resident (resident principal))
  (let
    (
      (resident-data (unwrap! (map-get? residents resident) err-not-resident))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active resident-data) err-not-resident)

    (map-set residents resident (merge resident-data { active: false }))
    (var-set total-residents (- (var-get total-residents) u1))
    (ok true)
  )
)

;; Create a new governance proposal
(define-public (create-proposal
  (title (string-utf8 100))
  (description (string-utf8 500))
  (proposal-type (string-ascii 20))
  (target-amount uint))
  (let
    (
      (proposer-data (unwrap! (map-get? residents tx-sender) err-not-resident))
      (proposal-id (var-get proposal-nonce))
    )
    (asserts! (get active proposer-data) err-not-resident)

    (map-set proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      proposal-type: proposal-type,
      start-block: burn-block-height,
      end-block: (+ burn-block-height voting-period),
      yes-votes: u0,
      no-votes: u0,
      executed: false,
      target-amount: target-amount
    })

    (var-set proposal-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (voter-data (unwrap! (map-get? residents tx-sender) err-not-resident))
      (voter-power (get voting-power voter-data))
    )
    (asserts! (get active voter-data) err-not-resident)
    (asserts! (<= burn-block-height (get end-block proposal)) err-proposal-expired)
    (asserts! (not (get executed proposal)) err-proposal-concluded)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-yes, voting-power: voter-power }
    )

    ;; Update proposal vote counts
    (if vote-yes
      (map-set proposals proposal-id (merge proposal { yes-votes: (+ (get yes-votes proposal) voter-power) }))
      (map-set proposals proposal-id (merge proposal { no-votes: (+ (get no-votes proposal) voter-power) }))
    )

    (ok true)
  )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
      (total-voting-power (calculate-total-voting-power))
    )
    (asserts! (> burn-block-height (get end-block proposal)) err-proposal-expired)
    (asserts! (not (get executed proposal)) err-proposal-concluded)

    ;; Check quorum
    (asserts! (>= (* total-votes u100) (* total-voting-power quorum-percentage)) err-insufficient-votes)

    ;; Check approval
    (asserts! (>= (* (get yes-votes proposal) u100) (* total-votes approval-threshold)) err-insufficient-votes)

    ;; Mark as executed
    (map-set proposals proposal-id (merge proposal { executed: true }))

    (ok true)
  )
)

;; Contribute funds to association treasury
(define-public (contribute-to-treasury (amount uint))
  (let
    (
      (contributor-data (unwrap! (map-get? residents tx-sender) err-not-resident))
    )
    (asserts! (get active contributor-data) err-not-resident)
    (asserts! (> amount u0) err-invalid-amount)

    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set association-treasury (+ (var-get association-treasury) amount))
    (ok true)
  )
)

;; Register a community asset
(define-public (register-asset
  (asset-id (string-ascii 50))
  (asset-type (string-ascii 30))
  (description (string-utf8 200))
  (value uint)
  (manager principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set community-assets asset-id {
      asset-type: asset-type,
      description: description,
      value: value,
      manager: manager
    })

    (ok true)
  )
)

;; Transfer voting tokens between residents
(define-public (transfer-voting-tokens (amount uint) (recipient principal))
  (let
    (
      (sender-data (unwrap! (map-get? residents tx-sender) err-not-resident))
      (recipient-data (unwrap! (map-get? residents recipient) err-not-resident))
    )
    (asserts! (get active sender-data) err-not-resident)
    (asserts! (get active recipient-data) err-not-resident)
    (asserts! (>= (get voting-power sender-data) amount) err-not-enough-tokens)

    ;; Update voting power
    (map-set residents tx-sender (merge sender-data { voting-power: (- (get voting-power sender-data) amount) }))
    (map-set residents recipient (merge recipient-data { voting-power: (+ (get voting-power recipient-data) amount) }))

    ;; Transfer tokens
    (try! (ft-transfer? resident-token amount tx-sender recipient))
    (ok true)
  )
)

;; read only functions
;;

;; Get resident information
(define-read-only (get-resident-info (resident principal))
  (ok (map-get? residents resident))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

;; Get vote record
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get community asset information
(define-read-only (get-asset (asset-id (string-ascii 50)))
  (ok (map-get? community-assets asset-id))
)

;; Get total number of active residents
(define-read-only (get-total-residents)
  (ok (var-get total-residents))
)

;; Get association treasury balance
(define-read-only (get-treasury-balance)
  (ok (var-get association-treasury))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
  (ok (var-get proposal-nonce))
)

;; Check if proposal has reached quorum
(define-read-only (check-quorum (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
      (total-voting-power (calculate-total-voting-power))
    )
    (ok (>= (* total-votes u100) (* total-voting-power quorum-percentage)))
  )
)

;; Check if proposal is approved
(define-read-only (check-approval (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
    )
    (if (is-eq total-votes u0)
      (ok false)
      (ok (>= (* (get yes-votes proposal) u100) (* total-votes approval-threshold)))
    )
  )
)

;; Get voting token balance
(define-read-only (get-balance (account principal))
  (ok (ft-get-balance resident-token account))
)

;; Get token name
(define-read-only (get-token-name)
  (ok "EstateProtocol Resident Token")
)

;; Get token symbol
(define-read-only (get-token-symbol)
  (ok "EPRT")
)

;; private functions
;;

;; Calculate total voting power across all active residents
(define-private (calculate-total-voting-power)
  ;; This is a simplified version - in production, you'd need to iterate
  ;; through all residents to sum their voting power
  ;; For now, returning a placeholder based on total residents * average voting power
  (* (var-get total-residents) u100)
)
