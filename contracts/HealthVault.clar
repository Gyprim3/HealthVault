;; HealthVault - Health data management and wellness incentive platform
(define-data-var health-administrator principal tx-sender)
(define-data-var total-wellness-points uint u0)
(define-data-var wellness-multiplier uint u30) ;; wellness multiplier per health metric
(define-data-var last-wellness-evaluation uint u0)

(define-map health-metrics principal uint)
(define-map wellness-categories principal (string-utf8 64))
(define-map approved-categories (string-utf8 64) bool)

;; Error codes
(define-constant err-unauthorized-admin (err u4100))
(define-constant err-admin-already-set (err u4101))
(define-constant err-invalid-wellness-points (err u4102))
(define-constant err-no-wellness-rewards (err u4103))
(define-constant err-no-health-data (err u4104))
(define-constant err-invalid-wellness-category (err u4105))
(define-constant err-category-not-approved (err u4106))

;; Verify administrator authorization
(define-private (is-health-administrator (caller principal))
  (begin
    (asserts! (is-eq caller (var-get health-administrator)) err-unauthorized-admin)
    (ok true)))

;; Initialize health management program
(define-public (establish-health-program (administrator principal))
  (begin
    (asserts! (is-none (map-get? health-metrics administrator)) err-admin-already-set)
    (var-set health-administrator administrator)
    (ok "HealthVault wellness management program established")))

;; Approve wellness category for tracking
(define-public (approve-wellness-category (category (string-utf8 64)))
  (begin
    (try! (is-health-administrator tx-sender))
    (asserts! (> (len category) u0) err-invalid-wellness-category)
    (map-set approved-categories category true)
    (ok "Wellness category approved for health tracking")))

;; Record health metrics progress
(define-public (record-health-metrics (wellness-points uint) (wellness-category (string-utf8 64)))
  (begin
    (asserts! (> wellness-points u0) err-invalid-wellness-points)
    (asserts! (default-to false (map-get? approved-categories wellness-category)) err-category-not-approved)
    
    (let ((current-metrics (default-to u0 (map-get? health-metrics tx-sender))))
      (map-set health-metrics tx-sender (+ current-metrics wellness-points))
      (map-set wellness-categories tx-sender wellness-category)
      (var-set total-wellness-points (+ (var-get total-wellness-points) wellness-points))
      (ok (+ current-metrics wellness-points)))))

;; Evaluate wellness rewards
(define-public (evaluate-wellness-rewards)
  (begin
    (try! (is-health-administrator tx-sender))
    (let ((current-evaluation (+ (var-get last-wellness-evaluation) u1))
          (total-points (var-get total-wellness-points)))
      (asserts! (> total-points (var-get last-wellness-evaluation)) err-no-wellness-rewards)
      
      (let ((wellness-reward-pool (* (var-get wellness-multiplier) total-points)))
        (var-set last-wellness-evaluation current-evaluation)
        (ok wellness-reward-pool)))))

;; Complete health certification and claim rewards
(define-public (complete-health-certification)
  (begin
    (let ((health-points (default-to u0 (map-get? health-metrics tx-sender))))
      (asserts! (> health-points u0) err-no-health-data)
      
      (let ((total-points (var-get total-wellness-points))
            (base-wellness-rewards (* (var-get wellness-multiplier) health-points))
            (health-ratio (/ (* health-points u100000) total-points)))
        
        (let ((final-wellness-rewards (/ (* health-ratio base-wellness-rewards) u100000)))
          (map-delete health-metrics tx-sender)
          (map-delete wellness-categories tx-sender)
          (var-set total-wellness-points (- (var-get total-wellness-points) health-points))
          (ok (+ health-points final-wellness-rewards)))))))

;; Read-only functions
(define-read-only (get-health-metrics (user principal))
  (default-to u0 (map-get? health-metrics user)))

(define-read-only (get-wellness-category (user principal))
  (map-get? wellness-categories user))

(define-read-only (get-total-wellness-points)
  (var-get total-wellness-points))

(define-read-only (is-category-approved (category (string-utf8 64)))
  (default-to false (map-get? approved-categories category)))
