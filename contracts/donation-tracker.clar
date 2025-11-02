;; GiveProof - Blockchain Donation Tracker Smart Contract
;; Enables transparent tracking of charitable donations and fund disbursements

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-found (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-campaign-expired (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-campaign-not-active (err u105))
(define-constant err-invalid-params (err u106))

;; Data Variables
(define-data-var campaign-counter uint u0)
(define-data-var donation-counter uint u0)
(define-data-var disbursement-counter uint u0)

;; Campaign Data Structure
(define-map campaigns
  { campaign-id: uint }
  {
    charity: principal,
    goal-amount: uint,
    raised-amount: uint,
    description: (string-ascii 500),
    title: (string-ascii 100),
    deadline-block: uint,
    created-at: uint,
    is-active: bool
  }
)

;; Donation Data Structure
(define-map donations
  { donation-id: uint }
  {
    campaign-id: uint,
    donor: principal,
    amount: uint,
    timestamp: uint,
    message: (string-ascii 200)
  }
)

;; Disbursement Data Structure
(define-map disbursements
  { disbursement-id: uint }
  {
    campaign-id: uint,
    amount: uint,
    description: (string-ascii 300),
    recipient: (string-ascii 100),
    timestamp: uint,
    disbursed-by: principal
  }
)

;; Campaign to Donations Index
(define-map campaign-donation-ids
  { campaign-id: uint }
  { donation-ids: (list 1000 uint) }
)

;; Campaign to Disbursements Index
(define-map campaign-disbursement-ids
  { campaign-id: uint }
  { disbursement-ids: (list 1000 uint) }
)

;; Donor to Donations Index
(define-map donor-donation-ids
  { donor: principal }
  { donation-ids: (list 1000 uint) }
)

;; Charity to Campaigns Index
(define-map charity-campaign-ids
  { charity: principal }
  { campaign-ids: (list 100 uint) }
)

;; Total disbursed per campaign
(define-map campaign-total-disbursed
  { campaign-id: uint }
  { total: uint }
)

;; Public Functions

;; Create a new fundraising campaign
(define-public (create-campaign (goal uint) (title (string-ascii 100)) (description (string-ascii 500)) (duration-blocks uint))
  (let
    (
      (new-campaign-id (+ (var-get campaign-counter) u1))
      (current-height burn-block-height)
      (deadline (+ current-height duration-blocks))
    )
    (asserts! (> goal u0) err-invalid-amount)
    (asserts! (> duration-blocks u0) err-invalid-params)
    
    (map-set campaigns
      { campaign-id: new-campaign-id }
      {
        charity: tx-sender,
        goal-amount: goal,
        raised-amount: u0,
        description: description,
        title: title,
        deadline-block: deadline,
        created-at: current-height,
        is-active: true
      }
    )
    
    ;; Update charity's campaign list
    (map-set charity-campaign-ids
      { charity: tx-sender }
      { campaign-ids: (unwrap! (as-max-len? (append (get-charity-campaigns tx-sender) new-campaign-id) u100) err-invalid-params) }
    )
    
    ;; Initialize empty lists
    (map-set campaign-donation-ids { campaign-id: new-campaign-id } { donation-ids: (list ) })
    (map-set campaign-disbursement-ids { campaign-id: new-campaign-id } { disbursement-ids: (list ) })
    (map-set campaign-total-disbursed { campaign-id: new-campaign-id } { total: u0 })
    
    (var-set campaign-counter new-campaign-id)
    (ok new-campaign-id)
  )
)

;; Make a donation to a campaign
(define-public (make-donation (campaign-id uint) (amount uint) (message (string-ascii 200)))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (new-donation-id (+ (var-get donation-counter) u1))
      (new-raised (+ (get raised-amount campaign) amount))
      (current-height burn-block-height)
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get is-active campaign) err-campaign-not-active)
    (asserts! (<= current-height (get deadline-block campaign)) err-campaign-expired)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record donation
    (map-set donations
      { donation-id: new-donation-id }
      {
        campaign-id: campaign-id,
        donor: tx-sender,
        amount: amount,
        timestamp: current-height,
        message: message
      }
    )
    
    ;; Update campaign raised amount
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { raised-amount: new-raised })
    )
    
    ;; Update campaign donation list
    (map-set campaign-donation-ids
      { campaign-id: campaign-id }
      { donation-ids: (unwrap! (as-max-len? (append (get-campaign-donation-list campaign-id) new-donation-id) u1000) err-invalid-params) }
    )
    
    ;; Update donor's donation list
    (map-set donor-donation-ids
      { donor: tx-sender }
      { donation-ids: (unwrap! (as-max-len? (append (get-donor-donation-list tx-sender) new-donation-id) u1000) err-invalid-params) }
    )
    
    (var-set donation-counter new-donation-id)
    (ok new-donation-id)
  )
)

;; Disburse funds from a campaign
(define-public (disburse-funds (campaign-id uint) (amount uint) (description (string-ascii 300)) (recipient (string-ascii 100)))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
      (total-disbursed (get-campaign-total-disbursed campaign-id))
      (available-funds (- (get raised-amount campaign) total-disbursed))
      (new-disbursement-id (+ (var-get disbursement-counter) u1))
      (new-total-disbursed (+ total-disbursed amount))
      (current-height burn-block-height)
    )
    (asserts! (is-eq tx-sender (get charity campaign)) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount available-funds) err-insufficient-funds)
    
    ;; Transfer STX from contract to charity
    (try! (as-contract (stx-transfer? amount tx-sender (get charity campaign))))
    
    ;; Record disbursement
    (map-set disbursements
      { disbursement-id: new-disbursement-id }
      {
        campaign-id: campaign-id,
        amount: amount,
        description: description,
        recipient: recipient,
        timestamp: current-height,
        disbursed-by: tx-sender
      }
    )
    
    ;; Update campaign disbursement list
    (map-set campaign-disbursement-ids
      { campaign-id: campaign-id }
      { disbursement-ids: (unwrap! (as-max-len? (append (get-campaign-disbursement-list campaign-id) new-disbursement-id) u1000) err-invalid-params) }
    )
    
    ;; Update total disbursed
    (map-set campaign-total-disbursed
      { campaign-id: campaign-id }
      { total: new-total-disbursed }
    )
    
    (var-set disbursement-counter new-disbursement-id)
    (ok new-disbursement-id)
  )
)

;; Mark campaign as inactive
(define-public (close-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get charity campaign)) err-unauthorized)
    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { is-active: false })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get campaign details
(define-read-only (get-campaign (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

;; Get donation details
(define-read-only (get-donation (donation-id uint))
  (map-get? donations { donation-id: donation-id })
)

;; Get disbursement details
(define-read-only (get-disbursement (disbursement-id uint))
  (map-get? disbursements { disbursement-id: disbursement-id })
)

;; Get campaign statistics
(define-read-only (get-campaign-stats (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign
      (let
        (
          (total-disbursed (get-campaign-total-disbursed campaign-id))
          (remaining (- (get raised-amount campaign) total-disbursed))
        )
        (ok {
          raised: (get raised-amount campaign),
          goal: (get goal-amount campaign),
          disbursed: total-disbursed,
          remaining: remaining,
          is-active: (get is-active campaign),
          deadline: (get deadline-block campaign)
        })
      )
    err-not-found
  )
)

;; Check if campaign goal is met
(define-read-only (is-campaign-goal-met (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign (ok (>= (get raised-amount campaign) (get goal-amount campaign)))
    err-not-found
  )
)

;; Get campaign status (active/expired/completed)
(define-read-only (get-campaign-status (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign
      (if (not (get is-active campaign))
        (ok "completed")
        (if (> burn-block-height (get deadline-block campaign))
          (ok "expired")
          (ok "active")
        )
      )
    err-not-found
  )
)

;; Get total amount disbursed for a campaign
(define-read-only (get-campaign-total-disbursed (campaign-id uint))
  (default-to u0 (get total (map-get? campaign-total-disbursed { campaign-id: campaign-id })))
)

;; Get list of donation IDs for a campaign
(define-read-only (get-campaign-donation-list (campaign-id uint))
  (default-to (list ) (get donation-ids (map-get? campaign-donation-ids { campaign-id: campaign-id })))
)

;; Get list of disbursement IDs for a campaign
(define-read-only (get-campaign-disbursement-list (campaign-id uint))
  (default-to (list ) (get disbursement-ids (map-get? campaign-disbursement-ids { campaign-id: campaign-id })))
)

;; Get list of donation IDs for a donor
(define-read-only (get-donor-donation-list (donor principal))
  (default-to (list ) (get donation-ids (map-get? donor-donation-ids { donor: donor })))
)

;; Get list of campaign IDs for a charity
(define-read-only (get-charity-campaigns (charity principal))
  (default-to (list ) (get campaign-ids (map-get? charity-campaign-ids { charity: charity })))
)

;; Get current counters
(define-read-only (get-campaign-counter)
  (ok (var-get campaign-counter))
)

(define-read-only (get-donation-counter)
  (ok (var-get donation-counter))
)

(define-read-only (get-disbursement-counter)
  (ok (var-get disbursement-counter))
)

;; Verify if a specific donation has been properly tracked
(define-read-only (verify-donation-exists (donation-id uint))
  (ok (is-some (map-get? donations { donation-id: donation-id })))
)

;; Calculate percentage of goal reached
(define-read-only (get-goal-percentage (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign
      (let
        (
          (raised (get raised-amount campaign))
          (goal (get goal-amount campaign))
        )
        (if (is-eq goal u0)
          (ok u0)
          (ok (/ (* raised u100) goal))
        )
      )
    err-not-found
  )
)

;; Get available balance for a campaign
(define-read-only (get-available-balance (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign
      (let
        (
          (total-disbursed (get-campaign-total-disbursed campaign-id))
          (raised (get raised-amount campaign))
        )
        (ok (- raised total-disbursed))
      )
    err-not-found
  )
)

;; Check if campaign can accept donations
(define-read-only (can-accept-donations (campaign-id uint))
  (match (map-get? campaigns { campaign-id: campaign-id })
    campaign
      (ok (and 
        (get is-active campaign)
        (<= burn-block-height (get deadline-block campaign))
      ))
    err-not-found
  )
)

;; title: donation-tracker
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

