# HealthVault

A decentralized health data management and wellness incentive platform ensuring privacy and rewarding healthy behaviors.

## Overview

HealthVault enables secure health data tracking while providing wellness incentives for maintaining healthy lifestyles. The platform ensures data privacy while creating transparent reward mechanisms for health-conscious behaviors.

## Features

- **Wellness Category Validation**: Health administrators can validate wellness tracking categories
- **Health Metrics Recording**: Secure recording of health metrics with wellness tokens
- **Incentive Distribution**: Automated wellness incentive allocation based on health contributions
- **Health Certification**: Complete certification process with wellness incentive rewards

## Smart Contract Functions

### Public Functions
- `establish-health-system`: Initialize the health data management system
- `validate-wellness-category`: Validate a wellness category for tracking
- `record-health-metrics`: Record health metrics and wellness data
- `assess-wellness-incentives`: Assess wellness incentive distribution
- `complete-health-certification`: Complete certification and claim incentives

### Read-Only Functions
- `get-health-metrics`: Get wellness tokens for a user
- `get-wellness-category`: Get wellness category for a user
- `get-total-wellness-tokens`: Get total wellness tokens in system
- `is-category-validated`: Check if wellness category is validated

## Getting Started

1. Deploy the contract to Stacks blockchain
2. Establish health system with authorized administrator
3. Validate wellness categories for tracking
4. Begin recording health metrics and wellness data

## License

MIT License
\`\`\`

```clarity file="project-4-creatorhub/contracts/creatorhub.clar"
;; CreatorHub - Digital content creation and royalty distribution platform
(define-data-var content-curator principal tx-sender)
(define-data-var total-creation-credits uint u0)
(define-data-var royalty-percentage uint u15) ;; royalty percentage per creation level
(define-data-var last-royalty-distribution uint u0)

(define-map creator-contributions principal uint)
(define-map content-genres principal (string-utf8 64))
(define-map certified-genres (string-utf8 64) bool)

;; Error codes
(define-constant err-unauthorized-curator (err u6100))
(define-constant err-curator-already-appointed (err u6101))
(define-constant err-invalid-creation-credits (err u6102))
(define-constant err-no-royalty-pool (err u6103))
(define-constant err-no-creator-contributions (err u6104))
(define-constant err-invalid-content-genre (err u6105))
(define-constant err-genre-not-certified (err u6106))

;; Verify curator authorization
(define-private (is-content-curator (caller principal))
  (begin
    (asserts! (is-eq caller (var-get content-curator)) err-unauthorized-curator)
    (ok true)))

;; Initialize digital content creation platform
(define-public (establish-creator-platform (curator principal))
  (begin
    (asserts! (is-none (map-get? creator-contributions curator)) err-curator-already-appointed)
    (var-set content-curator curator)
    (ok "CreatorHub digital content creation platform established")))

;; Certify content genre for creation tracking
(define-public (certify-content-genre (genre (string-utf8 64)))
  (begin
    (try! (is-content-curator tx-sender))
    (asserts! (> (len genre) u0) err-invalid-content-genre)
    (map-set certified-genres genre true)
    (ok "Content genre certified for creation tracking")))

;; Record digital content creation activities
(define-public (record-content-creation (creation-credits uint) (content-genre (string-utf8 64)))
  (begin
    (asserts! (> creation-credits u0) err-invalid-creation-credits)
    (asserts! (default-to false (map-get? certified-genres content-genre)) err-genre-not-certified)
    
    (let ((current-contributions (default-to u0 (map-get? creator-contributions tx-sender))))
      (map-set creator-contributions tx-sender (+ current-contributions creation-credits))
      (map-set content-genres tx-sender content-genre)
      (var-set total-creation-credits (+ (var-get total-creation-credits) creation-credits))
      (ok (+ current-contributions creation-credits)))))

;; Distribute content royalty rewards
(define-public (distribute-royalty-rewards)
  (begin
    (try! (is-content-curator tx-sender))
    (let ((current-distribution (+ (var-get last-royalty-distribution) u1))
          (total-credits (var-get total-creation-credits)))
      (asserts! (> total-credits (var-get last-royalty-distribution)) err-no-royalty-pool)
      
      (let ((royalty-reward-pool (* (var-get royalty-percentage) total-credits)))
        (var-set last-royalty-distribution current-distribution)
        (ok royalty-reward-pool)))))

;; Complete creator certification and claim royalty rewards
(define-public (complete-creator-certification)
  (begin
    (let ((contribution-credits (default-to u0 (map-get? creator-contributions tx-sender))))
      (asserts! (> contribution-credits u0) err-no-creator-contributions)
      
      (let ((total-credits (var-get total-creation-credits))
            (base-royalty-rewards (* (var-get royalty-percentage) contribution-credits))
            (creator-ratio (/ (* contribution-credits u100000) total-credits)))
        
        (let ((final-royalty-rewards (/ (* creator-ratio base-royalty-rewards) u100000)))
          (map-delete creator-contributions tx-sender)
          (map-delete content-genres tx-sender)
          (var-set total-creation-credits (- (var-get total-creation-credits) contribution-credits))
          (ok (+ contribution-credits final-royalty-rewards)))))))

;; Read-only functions
(define-read-only (get-creator-contributions (creator principal))
  (default-to u0 (map-get? creator-contributions creator)))

(define-read-only (get-content-genre (creator principal))
  (map-get? content-genres creator))

(define-read-only (get-total-creation-credits)
  (var-get total-creation-credits))

(define-read-only (is-genre-certified (genre (string-utf8 64)))
  (default-to false (map-get? certified-genres genre)))
