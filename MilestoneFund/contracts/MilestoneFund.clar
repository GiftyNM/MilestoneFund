;; MilestoneFund - Progressive Crowdfunding Platform
;; A transparent milestone-based funding protocol on Stacks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-initiative-not-active (err u104))
(define-constant err-initiative-closed (err u105))
(define-constant err-already-backed (err u106))
(define-constant err-unauthorized (err u107))

;; Data Variables
(define-data-var initiative-counter uint u0)
(define-data-var platform-fee-basis-points uint u200) ;; 2% (in basis points)

;; Data Maps
(define-map funding-initiatives
  uint
  {
    project-name: (string-ascii 50),
    project-info: (string-ascii 500),
    creator: principal,
    funding-target: uint,
    total-pledges: uint,
    opened-at: uint,
    deadline: uint,
    is-live: bool,
    is-closed: bool
  }
)

(define-map milestones
  { initiative-id: uint, milestone-id: uint }
  {
    recipient: principal,
    project-name: (string-ascii 50),
    project-info: (string-ascii 500),
    funds-released: uint,
    backer-count: uint,
    is-live: bool
  }
)

(define-map milestone-counter
  uint
  uint
)

(define-map pledge-records
  { initiative-id: uint, milestone-id: uint, backer: principal }
  {
    pledge-amount: uint,
    pledged-at: uint
  }
)

(define-map milestone-backers
  { initiative-id: uint, milestone-id: uint }
  (list 1000 principal)
)

;; Read-only functions
(define-read-only (get-funding-initiative (initiative-id uint))
  (map-get? funding-initiatives initiative-id)
)

(define-read-only (get-milestone (initiative-id uint) (milestone-id uint))
  (map-get? milestones { initiative-id: initiative-id, milestone-id: milestone-id })
)

(define-read-only (get-pledge-record (initiative-id uint) (milestone-id uint) (backer principal))
  (map-get? pledge-records { initiative-id: initiative-id, milestone-id: milestone-id, backer: backer })
)

(define-read-only (get-initiative-counter)
  (var-get initiative-counter)
)

(define-read-only (get-milestone-count (initiative-id uint))
  (default-to u0 (map-get? milestone-counter initiative-id))
)

;; Helper function for square root using lookup table approach
;; This calculates sqrt for common backer count values
(define-read-only (estimate-sqrt (n uint))
  (if (<= n u1)
    n
    (if (<= n u4)
      u2
      (if (<= n u9)
        u3
        (if (<= n u16)
          u4
          (if (<= n u25)
            u5
            (if (<= n u36)
              u6
              (if (<= n u49)
                u7
                (if (<= n u64)
                  u8
                  (if (<= n u81)
                    u9
                    (if (<= n u100)
                      u10
                      (if (<= n u144)
                        u12
                        (if (<= n u196)
                          u14
                          (if (<= n u256)
                            u16
                            (if (<= n u400)
                              u20
                              (if (<= n u625)
                                u25
                                (if (<= n u900)
                                  u30
                                  (if (<= n u1600)
                                    u40
                                    (if (<= n u2500)
                                      u50
                                      (if (<= n u10000)
                                        u100
                                        (if (<= n u40000)
                                          u200
                                          (if (<= n u90000)
                                            u300
                                            (if (<= n u160000)
                                              u400
                                              (if (<= n u1000000)
                                                u1000
                                                u1000
                                              )
                                            )
                                          )
                                        )
                                      )
                                    )
                                  )
                                )
                              )
                            )
                          )
                        )
                      )
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Calculate matching bonus for a milestone using quadratic formula
(define-read-only (calculate-matching-bonus (initiative-id uint) (milestone-id uint))
  (let
    (
      (initiative-info (unwrap! (get-funding-initiative initiative-id) u0))
      (milestone-info (unwrap! (get-milestone initiative-id milestone-id) u0))
      (available-target (get funding-target initiative-info))
      (num-backers (get backer-count milestone-info))
    )
    ;; Quadratic funding formula: sqrt(backer-count) * base-amount
    ;; In production, calculate sum of sqrt of individual pledges
    (if (> num-backers u0)
      (* (estimate-sqrt num-backers) u1000000) ;; 1 STX per sqrt of backers
      u0
    )
  )
)

;; Public functions

;; Initialize a new funding initiative
(define-public (launch-initiative 
  (project-name (string-ascii 50))
  (project-info (string-ascii 500))
  (duration-blocks uint))
  (let
    (
      (new-initiative-id (+ (var-get initiative-counter) u1))
      (opened-at stacks-block-height)
      (deadline (+ stacks-block-height duration-blocks))
    )
    (map-set funding-initiatives new-initiative-id {
      project-name: project-name,
      project-info: project-info,
      creator: tx-sender,
      funding-target: u0,
      total-pledges: u0,
      opened-at: opened-at,
      deadline: deadline,
      is-live: true,
      is-closed: false
    })
    (var-set initiative-counter new-initiative-id)
    (map-set milestone-counter new-initiative-id u0)
    (ok new-initiative-id)
  )
)

;; Contribute to funding target
(define-public (add-to-target (initiative-id uint) (amount uint))
  (let
    (
      (initiative-info (unwrap! (get-funding-initiative initiative-id) err-not-found))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set funding-initiatives initiative-id
      (merge initiative-info { funding-target: (+ (get funding-target initiative-info) amount) })
    )
    (ok true)
  )
)

;; Add a milestone to a funding initiative
(define-public (register-milestone
  (initiative-id uint)
  (project-name (string-ascii 50))
  (project-info (string-ascii 500)))
  (let
    (
      (initiative-info (unwrap! (get-funding-initiative initiative-id) err-not-found))
      (current-milestone-count (get-milestone-count initiative-id))
      (new-milestone-id (+ current-milestone-count u1))
    )
    (asserts! (get is-live initiative-info) err-initiative-not-active)
    (asserts! (< stacks-block-height (get deadline initiative-info)) err-initiative-closed)
    
    (map-set milestones 
      { initiative-id: initiative-id, milestone-id: new-milestone-id }
      {
        recipient: tx-sender,
        project-name: project-name,
        project-info: project-info,
        funds-released: u0,
        backer-count: u0,
        is-live: true
      }
    )
    (map-set milestone-counter initiative-id new-milestone-id)
    (ok new-milestone-id)
  )
)

;; Pledge backing for a milestone
(define-public (pledge-backing (initiative-id uint) (milestone-id uint) (amount uint))
  (let
    (
      (initiative-info (unwrap! (get-funding-initiative initiative-id) err-not-found))
      (milestone-info (unwrap! (get-milestone initiative-id milestone-id) err-not-found))
      (existing-pledge (get-pledge-record initiative-id milestone-id tx-sender))
    )
    (asserts! (get is-live initiative-info) err-initiative-not-active)
    (asserts! (>= stacks-block-height (get opened-at initiative-info)) err-initiative-not-active)
    (asserts! (< stacks-block-height (get deadline initiative-info)) err-initiative-closed)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-none existing-pledge) err-already-backed)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record pledge
    (map-set pledge-records
      { initiative-id: initiative-id, milestone-id: milestone-id, backer: tx-sender }
      { pledge-amount: amount, pledged-at: stacks-block-height }
    )
    
    ;; Update milestone stats
    (map-set milestones
      { initiative-id: initiative-id, milestone-id: milestone-id }
      (merge milestone-info {
        funds-released: (+ (get funds-released milestone-info) amount),
        backer-count: (+ (get backer-count milestone-info) u1)
      })
    )
    
    ;; Update initiative stats
    (map-set funding-initiatives initiative-id
      (merge initiative-info {
        total-pledges: (+ (get total-pledges initiative-info) amount)
      })
    )
    
    (ok true)
  )
)

;; Close funding initiative and enable disbursements
(define-public (close-initiative (initiative-id uint))
  (let
    (
      (initiative-info (unwrap! (get-funding-initiative initiative-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator initiative-info)) err-unauthorized)
    (asserts! (>= stacks-block-height (get deadline initiative-info)) err-initiative-not-active)
    (asserts! (not (get is-closed initiative-info)) err-already-exists)
    
    (map-set funding-initiatives initiative-id
      (merge initiative-info { is-closed: true, is-live: false })
    )
    (ok true)
  )
)

;; Disburse funds (for milestone recipients after initiative closes)
(define-public (disburse-funds (initiative-id uint) (milestone-id uint))
  (let
    (
      (initiative-info (unwrap! (get-funding-initiative initiative-id) err-not-found))
      (milestone-info (unwrap! (get-milestone initiative-id milestone-id) err-not-found))
      (matching-bonus (calculate-matching-bonus initiative-id milestone-id))
      (total-disbursement (+ (get funds-released milestone-info) matching-bonus))
    )
    (asserts! (is-eq tx-sender (get recipient milestone-info)) err-unauthorized)
    (asserts! (get is-closed initiative-info) err-initiative-not-active)
    
    ;; Transfer funds from contract to milestone recipient
    (try! (as-contract (stx-transfer? total-disbursement tx-sender (get recipient milestone-info))))
    
    ;; Mark milestone as inactive
    (map-set milestones
      { initiative-id: initiative-id, milestone-id: milestone-id }
      (merge milestone-info { is-live: false })
    )
    
    (ok total-disbursement)
  )
)

;; Admin function to adjust platform fee
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
    (var-set platform-fee-basis-points new-fee)
    (ok true)
  )
)