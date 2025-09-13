
;; title: Process Automation and Efficiency Improvement Smart Contract
;; version: 1.0.0
;; summary: Smart contract for automating public procurement processes and improving efficiency
;; description: This contract handles automated procurement workflows, bid evaluation,
;;              performance tracking, and efficiency optimization for government procurement.

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u700))
(define-constant ERR-PROCUREMENT-NOT-FOUND (err u701))
(define-constant ERR-BID-NOT-FOUND (err u702))
(define-constant ERR-INVALID-PARAMETERS (err u703))
(define-constant ERR-PROCUREMENT-CLOSED (err u704))
(define-constant ERR-ALREADY-AWARDED (err u705))
(define-constant ERR-INSUFFICIENT-BUDGET (err u706))

;; Procurement status definitions
(define-constant STATUS-OPEN "open")
(define-constant STATUS-CLOSED "closed")
(define-constant STATUS-AWARDED "awarded")
(define-constant STATUS-COMPLETED "completed")
(define-constant STATUS-CANCELLED "cancelled")

;; Priority levels
(define-constant PRIORITY-LOW "low")
(define-constant PRIORITY-MEDIUM "medium")
(define-constant PRIORITY-HIGH "high")
(define-constant PRIORITY-URGENT "urgent")

;; data vars
(define-data-var procurement-counter uint u0)
(define-data-var bid-counter uint u0)
(define-data-var contract-counter uint u0)
(define-data-var total-budget uint u0)
(define-data-var contract-paused bool false)

;; data maps
(define-map procurement-requests
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    requester: principal,
    budget: uint,
    category: (string-ascii 50),
    priority: (string-ascii 10),
    deadline: uint,
    requirements: (list 10 (string-ascii 100)),
    evaluation-criteria: (list 5 (string-ascii 100)),
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint,
    bid-count: uint,
    awarded-to: (optional principal)
  }
)

(define-map procurement-bids
  uint
  {
    procurement-id: uint,
    bidder: principal,
    bid-amount: uint,
    proposal: (string-ascii 1000),
    technical-score: uint,
    financial-score: uint,
    total-score: uint,
    compliance-status: bool,
    submitted-at: uint,
    evaluation-notes: (optional (string-ascii 300))
  }
)

(define-map awarded-contracts
  uint
  {
    procurement-id: uint,
    contractor: principal,
    contract-value: uint,
    start-date: uint,
    expected-completion: uint,
    milestones: (list 10 (string-ascii 100)),
    performance-score: uint,
    payment-schedule: (list 5 uint),
    completion-status: (string-ascii 20),
    created-at: uint
  }
)

(define-map performance-metrics
  uint
  {
    procurement-id: uint,
    time-to-award: uint,
    cost-savings: uint,
    vendor-participation: uint,
    quality-score: uint,
    efficiency-rating: uint,
    compliance-score: uint,
    calculated-at: uint
  }
)

(define-map automation-workflows
  (string-ascii 50)
  {
    workflow-name: (string-ascii 100),
    steps: (list 10 (string-ascii 100)),
    approval-levels: uint,
    automation-score: uint,
    processing-time: uint,
    success-rate: uint,
    is-active: bool
  }
)

;; public functions

;; Create a new procurement request
(define-public (create-procurement-request 
                (title (string-ascii 100))
                (description (string-ascii 500))
                (budget uint)
                (category (string-ascii 50))
                (priority (string-ascii 10))
                (deadline-days uint)
                (requirements (list 10 (string-ascii 100)))
                (evaluation-criteria (list 5 (string-ascii 100))))
  (let ((procurement-id (+ (var-get procurement-counter) u1)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (> (len title) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> budget u0) ERR-INVALID-PARAMETERS)
    (asserts! (> deadline-days u0) ERR-INVALID-PARAMETERS)
    (asserts! (is-valid-priority priority) ERR-INVALID-PARAMETERS)
    
    (map-set procurement-requests procurement-id {
      title: title,
      description: description,
      requester: tx-sender,
      budget: budget,
      category: category,
      priority: priority,
      deadline: (+ block-height (* deadline-days u144)), ;; Convert days to blocks
      requirements: requirements,
      evaluation-criteria: evaluation-criteria,
      status: STATUS-OPEN,
      created-at: block-height,
      updated-at: block-height,
      bid-count: u0,
      awarded-to: none
    })
    
    (var-set procurement-counter procurement-id)
    (var-set total-budget (+ (var-get total-budget) budget))
    (ok procurement-id)
  )
)

;; Submit a bid for a procurement request
(define-public (submit-bid 
                (procurement-id uint)
                (bid-amount uint)
                (proposal (string-ascii 1000)))
  (let (
    (bid-id (+ (var-get bid-counter) u1))
    (procurement (unwrap! (map-get? procurement-requests procurement-id) ERR-PROCUREMENT-NOT-FOUND))
  )
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status procurement) STATUS-OPEN) ERR-PROCUREMENT-CLOSED)
    (asserts! (< block-height (get deadline procurement)) ERR-PROCUREMENT-CLOSED)
    (asserts! (> bid-amount u0) ERR-INVALID-PARAMETERS)
    (asserts! (<= bid-amount (get budget procurement)) ERR-INSUFFICIENT-BUDGET)
    
    (map-set procurement-bids bid-id {
      procurement-id: procurement-id,
      bidder: tx-sender,
      bid-amount: bid-amount,
      proposal: proposal,
      technical-score: u0,
      financial-score: (calculate-financial-score bid-amount (get budget procurement)),
      total-score: u0,
      compliance-status: true,
      submitted-at: block-height,
      evaluation-notes: none
    })
    
    ;; Update bid count
    (map-set procurement-requests procurement-id 
      (merge procurement {bid-count: (+ (get bid-count procurement) u1)}))
    
    (var-set bid-counter bid-id)
    (ok bid-id)
  )
)

;; Evaluate bids for a procurement
(define-public (evaluate-bid 
                (bid-id uint)
                (technical-score uint)
                (evaluation-notes (string-ascii 300)))
  (let ((bid (unwrap! (map-get? procurement-bids bid-id) ERR-BID-NOT-FOUND)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (<= technical-score u100) ERR-INVALID-PARAMETERS)
    
    (let ((total-score (+ technical-score (get financial-score bid))))
      (map-set procurement-bids bid-id 
        (merge bid {
          technical-score: technical-score,
          total-score: total-score,
          evaluation-notes: (some evaluation-notes)
        }))
    )
    (ok true)
  )
)

;; Award contract to winning bidder
(define-public (award-contract 
                (procurement-id uint)
                (winning-bid-id uint)
                (contract-terms (list 10 (string-ascii 100)))
                (milestones (list 10 (string-ascii 100)))
                (payment-schedule (list 5 uint)))
  (let (
    (contract-id (+ (var-get contract-counter) u1))
    (procurement (unwrap! (map-get? procurement-requests procurement-id) ERR-PROCUREMENT-NOT-FOUND))
    (winning-bid (unwrap! (map-get? procurement-bids winning-bid-id) ERR-BID-NOT-FOUND))
  )
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status procurement) STATUS-OPEN) ERR-ALREADY-AWARDED)
    (asserts! (is-eq (get procurement-id winning-bid) procurement-id) ERR-INVALID-PARAMETERS)
    
    ;; Update procurement status
    (map-set procurement-requests procurement-id 
      (merge procurement {
        status: STATUS-AWARDED,
        awarded-to: (some (get bidder winning-bid)),
        updated-at: block-height
      }))
    
    ;; Create contract record
    (map-set awarded-contracts contract-id {
      procurement-id: procurement-id,
      contractor: (get bidder winning-bid),
      contract-value: (get bid-amount winning-bid),
      start-date: block-height,
      expected-completion: (+ block-height u4320), ;; ~30 days
      milestones: milestones,
      performance-score: u50,
      payment-schedule: payment-schedule,
      completion-status: "active",
      created-at: block-height
    })
    
    (var-set contract-counter contract-id)
    (ok contract-id)
  )
)

;; Track contract performance
(define-public (update-performance 
                (contract-id uint)
                (performance-score uint)
                (completion-percentage uint)
                (notes (string-ascii 300)))
  (let ((contract (unwrap! (map-get? awarded-contracts contract-id) ERR-PROCUREMENT-NOT-FOUND)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (or (is-eq tx-sender (get contractor contract)) 
                  (is-eq tx-sender CONTRACT-OWNER)) ERR-UNAUTHORIZED)
    (asserts! (<= performance-score u100) ERR-INVALID-PARAMETERS)
    
    (map-set awarded-contracts contract-id 
      (merge contract {
        performance-score: performance-score,
        completion-status: (if (>= completion-percentage u100) "completed" "active")
      }))
    (ok true)
  )
)

;; Calculate and store efficiency metrics
(define-public (calculate-efficiency-metrics 
                (procurement-id uint))
  (let (
    (procurement (unwrap! (map-get? procurement-requests procurement-id) ERR-PROCUREMENT-NOT-FOUND))
    (time-to-award (- block-height (get created-at procurement)))
    (cost-savings (calculate-cost-savings procurement-id))
  )
    (map-set performance-metrics procurement-id {
      procurement-id: procurement-id,
      time-to-award: time-to-award,
      cost-savings: cost-savings,
      vendor-participation: (get bid-count procurement),
      quality-score: u75,
      efficiency-rating: (calculate-efficiency-rating time-to-award cost-savings),
      compliance-score: u85,
      calculated-at: block-height
    })
    (ok true)
  )
)

;; read only functions

(define-read-only (get-procurement-request (procurement-id uint))
  (map-get? procurement-requests procurement-id)
)

(define-read-only (get-bid (bid-id uint))
  (map-get? procurement-bids bid-id)
)

(define-read-only (get-contract (contract-id uint))
  (map-get? awarded-contracts contract-id)
)

(define-read-only (get-performance-metrics (procurement-id uint))
  (map-get? performance-metrics procurement-id)
)

(define-read-only (get-contract-stats)
  {
    total-procurements: (var-get procurement-counter),
    total-bids: (var-get bid-counter),
    total-contracts: (var-get contract-counter),
    total-budget: (var-get total-budget),
    contract-paused: (var-get contract-paused)
  }
)

;; private functions

(define-private (is-valid-priority (priority (string-ascii 10)))
  (or 
    (is-eq priority PRIORITY-LOW)
    (is-eq priority PRIORITY-MEDIUM)
    (is-eq priority PRIORITY-HIGH)
    (is-eq priority PRIORITY-URGENT)
  )
)

(define-private (calculate-financial-score (bid-amount uint) (budget uint))
  (if (> budget u0)
    (- u100 (/ (* (- budget bid-amount) u100) budget))
    u0
  )
)

(define-private (calculate-cost-savings (procurement-id uint))
  (let ((procurement (unwrap! (map-get? procurement-requests procurement-id) u0)))
    (/ (get budget procurement) u10) ;; Simplified calculation
  )
)

(define-private (calculate-efficiency-rating (time-to-award uint) (cost-savings uint))
  (let (
    (time-score (if (<= time-to-award u1440) u50 u30)) ;; 10 days or less
    (savings-score (if (> cost-savings u1000) u30 u20))
  )
    (+ time-score savings-score)
  )
)

