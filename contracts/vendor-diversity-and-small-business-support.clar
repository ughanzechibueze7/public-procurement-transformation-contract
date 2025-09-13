
;; title: Vendor Diversity and Small Business Support Smart Contract
;; version: 1.0.0
;; summary: Smart contract for supporting vendor diversity and small business participation
;; description: This contract manages vendor registration, certification, diversity tracking,
;;              and small business support programs for public procurement.

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u800))
(define-constant ERR-VENDOR-NOT-FOUND (err u801))
(define-constant ERR-INVALID-PARAMETERS (err u802))
(define-constant ERR-ALREADY-REGISTERED (err u803))
(define-constant ERR-CERTIFICATION-NOT-FOUND (err u804))
(define-constant ERR-PROGRAM-NOT-FOUND (err u805))

;; Business size definitions
(define-constant SIZE-MICRO "micro")
(define-constant SIZE-SMALL "small")
(define-constant SIZE-MEDIUM "medium")
(define-constant SIZE-LARGE "large")

;; Certification types
(define-constant CERT-MINORITY "minority-owned")
(define-constant CERT-WOMEN "women-owned")
(define-constant CERT-VETERAN "veteran-owned")
(define-constant CERT-DISABLED "disabled-owned")
(define-constant CERT-DISADVANTAGED "disadvantaged")

;; data vars
(define-data-var vendor-counter uint u0)
(define-data-var certification-counter uint u0)
(define-data-var program-counter uint u0)
(define-data-var diversity-target uint u25) ;; 25% diversity target
(define-data-var small-business-target uint u30) ;; 30% small business target
(define-data-var contract-paused bool false)

;; data maps
(define-map registered-vendors
  principal
  {
    vendor-id: uint,
    company-name: (string-ascii 100),
    business-type: (string-ascii 50),
    business-size: (string-ascii 10),
    industry-categories: (list 10 (string-ascii 50)),
    is-small-business: bool,
    is-minority-owned: bool,
    certifications: (list 10 (string-ascii 30)),
    revenue: uint,
    employees: uint,
    registration-date: uint,
    last-updated: uint,
    verification-status: bool,
    performance-rating: uint
  }
)

(define-map vendor-certifications
  uint
  {
    vendor: principal,
    certification-type: (string-ascii 30),
    issuing-authority: (string-ascii 100),
    certification-number: (string-ascii 50),
    issue-date: uint,
    expiry-date: uint,
    verification-status: bool,
    supporting-documents: (list 5 (string-ascii 200))
  }
)

(define-map diversity-programs
  uint
  {
    program-name: (string-ascii 100),
    description: (string-ascii 500),
    target-groups: (list 10 (string-ascii 30)),
    benefits: (list 10 (string-ascii 100)),
    eligibility-criteria: (list 10 (string-ascii 100)),
    funding-amount: uint,
    participants: (list 50 principal),
    start-date: uint,
    end-date: uint,
    is-active: bool
  }
)

(define-map procurement-opportunities
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    set-aside-type: (string-ascii 30),
    target-groups: (list 5 (string-ascii 30)),
    minimum-requirements: (list 10 (string-ascii 100)),
    budget: uint,
    deadline: uint,
    qualified-vendors: (list 20 principal),
    diversity-points: uint,
    created-at: uint
  }
)

(define-map diversity-metrics
  uint
  {
    reporting-period: uint,
    total-contracts: uint,
    diverse-vendor-contracts: uint,
    small-business-contracts: uint,
    diversity-percentage: uint,
    small-business-percentage: uint,
    total-value: uint,
    diverse-vendor-value: uint,
    calculated-at: uint
  }
)

(define-map vendor-performance
  principal
  {
    contracts-completed: uint,
    on-time-delivery: uint,
    quality-score: uint,
    client-satisfaction: uint,
    cost-effectiveness: uint,
    overall-rating: uint,
    last-evaluation: uint
  }
)

;; public functions

;; Register a new vendor
(define-public (register-vendor 
                (company-name (string-ascii 100))
                (business-type (string-ascii 50))
                (business-size (string-ascii 10))
                (industry-categories (list 10 (string-ascii 50)))
                (revenue uint)
                (employees uint)
                (certifications (list 10 (string-ascii 30))))
  (let ((vendor-id (+ (var-get vendor-counter) u1)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? registered-vendors tx-sender)) ERR-ALREADY-REGISTERED)
    (asserts! (> (len company-name) u0) ERR-INVALID-PARAMETERS)
    (asserts! (is-valid-business-size business-size) ERR-INVALID-PARAMETERS)
    
    (map-set registered-vendors tx-sender {
      vendor-id: vendor-id,
      company-name: company-name,
      business-type: business-type,
      business-size: business-size,
      industry-categories: industry-categories,
      is-small-business: (is-small-business-size business-size revenue employees),
      is-minority-owned: (has-diversity-certification certifications),
      certifications: certifications,
      revenue: revenue,
      employees: employees,
      registration-date: block-height,
      last-updated: block-height,
      verification-status: false,
      performance-rating: u50
    })
    
    ;; Initialize performance tracking
    (map-set vendor-performance tx-sender {
      contracts-completed: u0,
      on-time-delivery: u0,
      quality-score: u50,
      client-satisfaction: u50,
      cost-effectiveness: u50,
      overall-rating: u50,
      last-evaluation: block-height
    })
    
    (var-set vendor-counter vendor-id)
    (ok vendor-id)
  )
)

;; Submit certification for verification
(define-public (submit-certification 
                (certification-type (string-ascii 30))
                (issuing-authority (string-ascii 100))
                (certification-number (string-ascii 50))
                (expiry-date uint)
                (supporting-documents (list 5 (string-ascii 200))))
  (let ((cert-id (+ (var-get certification-counter) u1)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? registered-vendors tx-sender)) ERR-VENDOR-NOT-FOUND)
    (asserts! (> (len certification-type) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> expiry-date block-height) ERR-INVALID-PARAMETERS)
    
    (map-set vendor-certifications cert-id {
      vendor: tx-sender,
      certification-type: certification-type,
      issuing-authority: issuing-authority,
      certification-number: certification-number,
      issue-date: block-height,
      expiry-date: expiry-date,
      verification-status: false,
      supporting-documents: supporting-documents
    })
    
    (var-set certification-counter cert-id)
    (ok cert-id)
  )
)

;; Create a diversity support program
(define-public (create-diversity-program 
                (program-name (string-ascii 100))
                (description (string-ascii 500))
                (target-groups (list 10 (string-ascii 30)))
                (benefits (list 10 (string-ascii 100)))
                (eligibility-criteria (list 10 (string-ascii 100)))
                (funding-amount uint)
                (duration-days uint))
  (let ((program-id (+ (var-get program-counter) u1)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> (len program-name) u0) ERR-INVALID-PARAMETERS)
    (asserts! (> funding-amount u0) ERR-INVALID-PARAMETERS)
    
    (map-set diversity-programs program-id {
      program-name: program-name,
      description: description,
      target-groups: target-groups,
      benefits: benefits,
      eligibility-criteria: eligibility-criteria,
      funding-amount: funding-amount,
      participants: (list),
      start-date: block-height,
      end-date: (+ block-height (* duration-days u144)),
      is-active: true
    })
    
    (var-set program-counter program-id)
    (ok program-id)
  )
)

;; Apply for diversity program participation
(define-public (apply-for-program 
                (program-id uint)
                (application-details (string-ascii 500)))
  (let (
    (program (unwrap! (map-get? diversity-programs program-id) ERR-PROGRAM-NOT-FOUND))
    (vendor (unwrap! (map-get? registered-vendors tx-sender) ERR-VENDOR-NOT-FOUND))
  )
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (get is-active program) ERR-PROGRAM-NOT-FOUND)
    (asserts! (< block-height (get end-date program)) ERR-PROGRAM-NOT-FOUND)
    (asserts! (is-eligible-for-program tx-sender program-id) ERR-INVALID-PARAMETERS)
    
    ;; Add vendor to program participants
    (let ((current-participants (get participants program)))
      (map-set diversity-programs program-id 
        (merge program {
          participants: (unwrap! (as-max-len? (append current-participants tx-sender) u50) ERR-INVALID-PARAMETERS)
        }))
    )
    (ok true)
  )
)

;; Verify vendor certification
(define-public (verify-certification 
                (cert-id uint)
                (is-approved bool))
  (let ((certification (unwrap! (map-get? vendor-certifications cert-id) ERR-CERTIFICATION-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    
    (map-set vendor-certifications cert-id 
      (merge certification {verification-status: is-approved}))
    
    ;; Update vendor diversity status if approved
    (if is-approved
      (let ((vendor (unwrap! (map-get? registered-vendors (get vendor certification)) ERR-VENDOR-NOT-FOUND)))
        (map-set registered-vendors (get vendor certification)
          (merge vendor {is-minority-owned: true, verification-status: true}))
        (ok true)
      )
      (ok false)
    )
  )
)

;; Update vendor performance
(define-public (update-vendor-performance 
                (vendor principal)
                (quality-score uint)
                (delivery-rating uint)
                (satisfaction-score uint))
  (let ((performance (default-to 
    {contracts-completed: u0, on-time-delivery: u0, quality-score: u50,
     client-satisfaction: u50, cost-effectiveness: u50, overall-rating: u50,
     last-evaluation: block-height}
    (map-get? vendor-performance vendor))))
    
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (and (<= quality-score u100) (<= delivery-rating u100) (<= satisfaction-score u100)) ERR-INVALID-PARAMETERS)
    
    (let (
      (new-overall-rating (/ (+ quality-score delivery-rating satisfaction-score) u3))
    )
      (map-set vendor-performance vendor 
        (merge performance {
          quality-score: quality-score,
          client-satisfaction: satisfaction-score,
          overall-rating: new-overall-rating,
          last-evaluation: block-height
        }))
      
      ;; Update vendor rating
      (let ((vendor-info (map-get? registered-vendors vendor)))
        (match vendor-info
          info (map-set registered-vendors vendor 
                 (merge info {performance-rating: new-overall-rating}))
          true
        )
      )
    )
    (ok true)
  )
)

;; Calculate diversity metrics
(define-public (calculate-diversity-metrics 
                (reporting-period uint)
                (total-contracts uint)
                (total-value uint))
  (let (
    (diverse-contracts (calculate-diverse-vendor-contracts))
    (small-business-contracts (calculate-small-business-contracts))
    (diversity-percentage (if (> total-contracts u0) (/ (* diverse-contracts u100) total-contracts) u0))
    (small-business-percentage (if (> total-contracts u0) (/ (* small-business-contracts u100) total-contracts) u0))
  )
    (map-set diversity-metrics reporting-period {
      reporting-period: reporting-period,
      total-contracts: total-contracts,
      diverse-vendor-contracts: diverse-contracts,
      small-business-contracts: small-business-contracts,
      diversity-percentage: diversity-percentage,
      small-business-percentage: small-business-percentage,
      total-value: total-value,
      diverse-vendor-value: (/ (* total-value diversity-percentage) u100),
      calculated-at: block-height
    })
    (ok diversity-percentage)
  )
)

;; read only functions

(define-read-only (get-vendor (vendor principal))
  (map-get? registered-vendors vendor)
)

(define-read-only (get-certification (cert-id uint))
  (map-get? vendor-certifications cert-id)
)

(define-read-only (get-diversity-program (program-id uint))
  (map-get? diversity-programs program-id)
)

(define-read-only (get-vendor-performance (vendor principal))
  (map-get? vendor-performance vendor)
)

(define-read-only (get-diversity-metrics (reporting-period uint))
  (map-get? diversity-metrics reporting-period)
)

(define-read-only (get-contract-stats)
  {
    total-vendors: (var-get vendor-counter),
    total-certifications: (var-get certification-counter),
    total-programs: (var-get program-counter),
    diversity-target: (var-get diversity-target),
    small-business-target: (var-get small-business-target)
  }
)

;; private functions

(define-private (is-valid-business-size (size (string-ascii 10)))
  (or 
    (is-eq size SIZE-MICRO)
    (is-eq size SIZE-SMALL)
    (is-eq size SIZE-MEDIUM)
    (is-eq size SIZE-LARGE)
  )
)

(define-private (is-small-business-size (size (string-ascii 10)) (revenue uint) (employees uint))
  (or 
    (is-eq size SIZE-MICRO)
    (is-eq size SIZE-SMALL)
    (and (<= revenue u5000000) (<= employees u50))
  )
)

(define-private (has-diversity-certification (certifications (list 10 (string-ascii 30))))
  (or 
    (is-some (index-of certifications CERT-MINORITY))
    (is-some (index-of certifications CERT-WOMEN))
    (is-some (index-of certifications CERT-VETERAN))
    (is-some (index-of certifications CERT-DISABLED))
    (is-some (index-of certifications CERT-DISADVANTAGED))
  )
)

(define-private (is-eligible-for-program (vendor principal) (program-id uint))
  (let (
    (vendor-info (unwrap! (map-get? registered-vendors vendor) false))
    (program (unwrap! (map-get? diversity-programs program-id) false))
  )
    (or 
      (get is-small-business vendor-info)
      (get is-minority-owned vendor-info)
    )
  )
)

(define-private (calculate-diverse-vendor-contracts)
  (/ (var-get vendor-counter) u4) ;; Simplified calculation
)

(define-private (calculate-small-business-contracts)
  (/ (var-get vendor-counter) u3) ;; Simplified calculation
)

