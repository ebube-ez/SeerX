;; Decentralized Prediction Market
;; Allows users to create markets for future events and bet on outcomes
;; Market creators define possible outcomes and set resolution date
;; Users can buy shares in outcomes, with payouts distributed to winners

;; Error constants
(define-constant ERR-MISSING (err u100))
(define-constant ERR-FORBIDDEN (err u101))
(define-constant ERR-BAD-PARAMS (err u102))
(define-constant ERR-ALREADY-RESOLVED (err u103))
(define-constant ERR-PAST-DEADLINE (err u104))
(define-constant ERR-NOT-READY (err u105))
(define-constant ERR-NO-STAKE (err u106))
(define-constant ERR-LOW-BALANCE (err u107))
(define-constant ERR-XFER-FAIL (err u108))

(define-data-var market-counter uint u0)

(define-map market-registry
  { market-id: uint }
  {
    creator: principal,
    question: (string-ascii 256),
    outcome-count: uint,
    resolution-block: uint,
    is-resolved: bool,
    winning-outcome: (optional uint),
    total-staked: uint
  }
)

(define-map outcome-registry
  { market-id: uint, outcome-id: uint }
  {
    description: (string-ascii 64),
    staked-amount: uint
  }
)

(define-map position-registry
  { market-id: uint, outcome-id: uint, user: principal }
  { amount: uint }
)

;; Helper function to check if market exists and return it
(define-private (fetch-market (market-id uint))
  (map-get? market-registry { market-id: market-id })
)

;; Helper function to check if outcome exists and return it
(define-private (fetch-outcome (market-id uint) (outcome-id uint))
  (map-get? outcome-registry { market-id: market-id, outcome-id: outcome-id })
)

;; Create a new prediction market
(define-public (new-market (question (string-ascii 256)) (outcome-count uint) (blocks-until-resolution uint))
  (let
    ((market-id (var-get market-counter))
     (resolution-block (+ block-height blocks-until-resolution)))
    
    ;; Validate parameters
    (asserts! (> outcome-count u0) ERR-BAD-PARAMS)
    (asserts! (<= outcome-count u100) ERR-BAD-PARAMS) ;; Reasonable upper limit
    (asserts! (> blocks-until-resolution u1000) ERR-BAD-PARAMS)
    (asserts! (> (len question) u0) ERR-BAD-PARAMS) ;; Question cannot be empty
    
    ;; Create the market
    (map-set market-registry
      { market-id: market-id }
      {
        creator: tx-sender,
        question: question,
        outcome-count: outcome-count,
        resolution-block: resolution-block,
        is-resolved: false,
        winning-outcome: none,
        total-staked: u0
      }
    )
    
    ;; Increment market counter
    (var-set market-counter (+ market-id u1))
    
    (ok market-id)
  )
)

;; Define an outcome for a market
(define-public (add-outcome (market-id uint) (outcome-id uint) (description (string-ascii 64)))
  (let
    ((market (unwrap! (fetch-market market-id) ERR-MISSING)))
    
    ;; Validate conditions
    (asserts! (is-eq tx-sender (get creator market)) ERR-FORBIDDEN)
    (asserts! (< outcome-id (get outcome-count market)) ERR-BAD-PARAMS)
    (asserts! (not (get is-resolved market)) ERR-ALREADY-RESOLVED)
    (asserts! (> (len description) u0) ERR-BAD-PARAMS) ;; Description cannot be empty
    
    ;; Check if outcome already exists to prevent overwriting
    (asserts! (is-none (map-get? outcome-registry { market-id: market-id, outcome-id: outcome-id })) ERR-BAD-PARAMS)
    
    ;; Set the outcome
    (map-set outcome-registry
      { market-id: market-id, outcome-id: outcome-id }
      { description: description, staked-amount: u0 }
    )
    
    (ok true)
  )
)

;; Stake on a specific outcome
(define-public (place-stake (market-id uint) (outcome-id uint) (amount uint))
  (let
    ((market (unwrap! (fetch-market market-id) ERR-MISSING))
     (outcome (unwrap! (fetch-outcome market-id outcome-id) ERR-MISSING))
     (user-position-key { market-id: market-id, outcome-id: outcome-id, user: tx-sender })
     (user-position (default-to { amount: u0 } (map-get? position-registry user-position-key)))
     (new-amount (+ (get amount user-position) amount))
     (new-staked-amount (+ (get staked-amount outcome) amount))
     (new-total-staked (+ (get total-staked market) amount)))
    
    ;; Validate conditions
    (asserts! (not (get is-resolved market)) ERR-ALREADY-RESOLVED)
    (asserts! (< block-height (get resolution-block market)) ERR-PAST-DEADLINE)
    (asserts! (> amount u0) ERR-BAD-PARAMS)
    
    ;; Check for overflow in staking amounts
    (asserts! (>= new-amount amount) ERR-BAD-PARAMS) ;; Overflow check
    (asserts! (>= new-staked-amount (get staked-amount outcome)) ERR-BAD-PARAMS) ;; Overflow check
    (asserts! (>= new-total-staked (get total-staked market)) ERR-BAD-PARAMS) ;; Overflow check
    
    ;; Transfer STX from user to contract - FIXED: Using unwrap! with proper error handling
    (unwrap! (stx-transfer? amount tx-sender (as-contract tx-sender)) ERR-XFER-FAIL)
    
    ;; Update user position
    (map-set position-registry user-position-key { amount: new-amount })
    
    ;; Update outcome staked amount
    (map-set outcome-registry
      { market-id: market-id, outcome-id: outcome-id }
      (merge outcome { staked-amount: new-staked-amount })
    )
    
    ;; Update market total staked
    (map-set market-registry
      { market-id: market-id }
      (merge market { total-staked: new-total-staked })
    )
    
    (ok true)
  )
)

;; Resolve a market by setting the winning outcome
(define-public (finalize-market (market-id uint) (winning-outcome uint))
  (let
    ((market (unwrap! (fetch-market market-id) ERR-MISSING)))
    
    ;; Validate conditions
    (asserts! (is-eq tx-sender (get creator market)) ERR-FORBIDDEN)
    (asserts! (not (get is-resolved market)) ERR-ALREADY-RESOLVED)
    (asserts! (>= block-height (get resolution-block market)) ERR-NOT-READY)
    (asserts! (< winning-outcome (get outcome-count market)) ERR-BAD-PARAMS)
    
    ;; Ensure the winning outcome actually exists (was defined)
    (asserts! (is-some (map-get? outcome-registry { market-id: market-id, outcome-id: winning-outcome })) ERR-MISSING)
    
    ;; Mark market as resolved
    (map-set market-registry
      { market-id: market-id }
      (merge market { is-resolved: true, winning-outcome: (some winning-outcome) })
    )
    
    (ok true)
  )
)

;; Claim winnings from a resolved market
(define-public (claim-reward (market-id uint))
  (let
    ((market (unwrap! (fetch-market market-id) ERR-MISSING))
     (winning-outcome (unwrap! (get winning-outcome market) ERR-MISSING))
     (user-position-key { market-id: market-id, outcome-id: winning-outcome, user: tx-sender })
     (user-position (unwrap! (map-get? position-registry user-position-key) ERR-NO-STAKE))
     (winning-outcome-data (unwrap! (fetch-outcome market-id winning-outcome) ERR-MISSING)))
    
    ;; Validate conditions
    (asserts! (get is-resolved market) ERR-ALREADY-RESOLVED)
    (asserts! (> (get amount user-position) u0) ERR-NO-STAKE)
    
    ;; Calculate reward with proper division handling
    (let
      ((user-stake (get amount user-position))
       (winning-pool (get staked-amount winning-outcome-data))
       (total-pool (get total-staked market))
       (reward (if (> winning-pool u0)
                   (/ (* user-stake total-pool) winning-pool)
                   u0)))
      
      ;; Ensure reward is reasonable (not zero and not exceeding total pool)
      (asserts! (> reward u0) ERR-BAD-PARAMS)
      (asserts! (<= reward total-pool) ERR-BAD-PARAMS)
      
      ;; Reset user position to prevent double claiming
      (map-set position-registry user-position-key { amount: u0 })
      
      ;; Transfer winnings to user - FIXED: Proper error handling for transfer
      (unwrap! (as-contract (stx-transfer? reward tx-sender tx-sender)) ERR-XFER-FAIL)
      
      (ok reward)
    )
  )
)

;; Read-only functions for querying contract state

;; Get market information
(define-read-only (fetch-market-info (market-id uint))
  (map-get? market-registry { market-id: market-id })
)

;; Get outcome information
(define-read-only (fetch-outcome-info (market-id uint) (outcome-id uint))
  (map-get? outcome-registry { market-id: market-id, outcome-id: outcome-id })
)

;; Get user position
(define-read-only (fetch-position (market-id uint) (outcome-id uint) (user principal))
  (map-get? position-registry { market-id: market-id, outcome-id: outcome-id, user: user })
)

;; Get total number of markets
(define-read-only (fetch-market-count)
  (var-get market-counter)
)

;; Check if market is active (not resolved and not expired)
(define-read-only (check-active (market-id uint))
  (match (map-get? market-registry { market-id: market-id })
    market (and 
             (not (get is-resolved market))
             (< block-height (get resolution-block market)))
    false
  )
)