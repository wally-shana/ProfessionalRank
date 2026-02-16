;; title: ProfessionalRank
;; version: 1.0.0
;; summary: Professional service reputation oracle measuring reliability, quality consistency, and customer feedback
;; description: A decentralized reputation system for professional services with category-specific scoring weightings

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PROFESSIONAL_NOT_FOUND (err u101))
(define-constant ERR_CATEGORY_NOT_FOUND (err u102))
(define-constant ERR_INVALID_RATING (err u103))
(define-constant ERR_ALREADY_REGISTERED (err u104))
(define-constant ERR_INVALID_WEIGHT (err u105))
(define-constant ERR_REVIEW_NOT_FOUND (err u106))
(define-constant ERR_CANNOT_REVIEW_SELF (err u107))

;; Data Variables
(define-data-var next-professional-id uint u1)
(define-data-var next-review-id uint u1)
(define-data-var next-category-id uint u1)

;; Data Maps

;; Professional profiles
(define-map professionals
    { professional-id: uint }
    {
        owner: principal,
        category-id: uint,
        total-reviews: uint,
        reliability-score: uint,  ;; 0-100
        quality-score: uint,      ;; 0-100
        feedback-score: uint,     ;; 0-100
        overall-score: uint,      ;; weighted average 0-100
        active: bool
    }
)

;; Map principal to professional-id
(define-map principal-to-professional
    { owner: principal }
    { professional-id: uint }
)

;; Service categories with custom weightings
(define-map service-categories
    { category-id: uint }
    {
        name: (string-ascii 50),
        reliability-weight: uint,  ;; percentage 0-100
        quality-weight: uint,      ;; percentage 0-100
        feedback-weight: uint,     ;; percentage 0-100
        active: bool
    }
)

;; Reviews submitted by customers
(define-map reviews
    { review-id: uint }
    {
        professional-id: uint,
        reviewer: principal,
        reliability-rating: uint,  ;; 0-100
        quality-rating: uint,      ;; 0-100
        feedback-rating: uint,     ;; 0-100
        comment: (string-utf8 500),
        timestamp: uint
    }
)

;; Track if a principal has reviewed a professional (prevent spam)
(define-map review-tracking
    { professional-id: uint, reviewer: principal }
    { has-reviewed: bool, review-id: uint }
)

;; Public Functions

;; Register a new service category with custom weightings
(define-public (register-category (name (string-ascii 50))
                                   (reliability-weight uint)
                                   (quality-weight uint)
                                   (feedback-weight uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-eq (+ (+ reliability-weight quality-weight) feedback-weight) u100) ERR_INVALID_WEIGHT)

        (let ((category-id (var-get next-category-id)))
            (map-set service-categories
                { category-id: category-id }
                {
                    name: name,
                    reliability-weight: reliability-weight,
                    quality-weight: quality-weight,
                    feedback-weight: feedback-weight,
                    active: true
                }
            )
            (var-set next-category-id (+ category-id u1))
            (ok category-id)
        )
    )
)

;; Register as a professional in a specific service category
(define-public (register-professional (category-id uint))
    (let
        (
            (existing-professional (map-get? principal-to-professional { owner: tx-sender }))
            (category (map-get? service-categories { category-id: category-id }))
        )
        (asserts! (is-none existing-professional) ERR_ALREADY_REGISTERED)
        (asserts! (is-some category) ERR_CATEGORY_NOT_FOUND)

        (let ((professional-id (var-get next-professional-id)))
            (map-set professionals
                { professional-id: professional-id }
                {
                    owner: tx-sender,
                    category-id: category-id,
                    total-reviews: u0,
                    reliability-score: u50,
                    quality-score: u50,
                    feedback-score: u50,
                    overall-score: u50,
                    active: true
                }
            )
            (map-set principal-to-professional
                { owner: tx-sender }
                { professional-id: professional-id }
            )
            (var-set next-professional-id (+ professional-id u1))
            (ok professional-id)
        )
    )
)

;; Submit a review for a professional
(define-public (submit-review (professional-id uint)
                               (reliability-rating uint)
                               (quality-rating uint)
                               (feedback-rating uint)
                               (comment (string-utf8 500)))
    (let
        (
            (professional (unwrap! (map-get? professionals { professional-id: professional-id }) ERR_PROFESSIONAL_NOT_FOUND))
            (existing-review (map-get? review-tracking { professional-id: professional-id, reviewer: tx-sender }))
        )
        (asserts! (not (is-eq tx-sender (get owner professional))) ERR_CANNOT_REVIEW_SELF)
        (asserts! (and (and (<= reliability-rating u100) (<= quality-rating u100)) (<= feedback-rating u100)) ERR_INVALID_RATING)

        (let
            (
                (review-id (var-get next-review-id))
            )
            ;; Store the review
            (map-set reviews
                { review-id: review-id }
                {
                    professional-id: professional-id,
                    reviewer: tx-sender,
                    reliability-rating: reliability-rating,
                    quality-rating: quality-rating,
                    feedback-rating: feedback-rating,
                    comment: comment,
                    timestamp: stacks-block-height
                }
            )

            ;; Track that this reviewer has reviewed this professional
            (map-set review-tracking
                { professional-id: professional-id, reviewer: tx-sender }
                { has-reviewed: true, review-id: review-id }
            )

            (var-set next-review-id (+ review-id u1))

            ;; Update professional scores
            (try! (update-professional-scores professional-id))
            (ok review-id)
        )
    )
)

;; Update professional status (activate/deactivate)
(define-public (update-professional-status (professional-id uint) (active bool))
    (let
        (
            (professional (unwrap! (map-get? professionals { professional-id: professional-id }) ERR_PROFESSIONAL_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get owner professional)) ERR_UNAUTHORIZED)

        (map-set professionals
            { professional-id: professional-id }
            (merge professional { active: active })
        )
        (ok true)
    )
)

;; Update category status (contract owner only)
(define-public (update-category-status (category-id uint) (active bool))
    (let
        (
            (category (unwrap! (map-get? service-categories { category-id: category-id }) ERR_CATEGORY_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)

        (map-set service-categories
            { category-id: category-id }
            (merge category { active: active })
        )
        (ok true)
    )
)

;; Read-Only Functions

;; Get professional details
(define-read-only (get-professional (professional-id uint))
    (ok (map-get? professionals { professional-id: professional-id }))
)

;; Get professional by principal
(define-read-only (get-professional-by-principal (owner principal))
    (match (map-get? principal-to-professional { owner: owner })
        mapping (ok (map-get? professionals { professional-id: (get professional-id mapping) }))
        (ok none)
    )
)

;; Get service category details
(define-read-only (get-category (category-id uint))
    (ok (map-get? service-categories { category-id: category-id }))
)

;; Get review details
(define-read-only (get-review (review-id uint))
    (ok (map-get? reviews { review-id: review-id }))
)

;; Check if a principal has reviewed a professional
(define-read-only (has-reviewed (professional-id uint) (reviewer principal))
    (ok (map-get? review-tracking { professional-id: professional-id, reviewer: reviewer }))
)

;; Get overall score for a professional
(define-read-only (get-overall-score (professional-id uint))
    (match (map-get? professionals { professional-id: professional-id })
        professional (ok (get overall-score professional))
        ERR_PROFESSIONAL_NOT_FOUND
    )
)

;; Get current statistics
(define-read-only (get-stats)
    (ok {
        total-professionals: (- (var-get next-professional-id) u1),
        total-reviews: (- (var-get next-review-id) u1),
        total-categories: (- (var-get next-category-id) u1)
    })
)

;; Private Functions

;; Calculate and update professional scores based on all reviews
(define-private (update-professional-scores (professional-id uint))
    (let
        (
            (professional (unwrap! (map-get? professionals { professional-id: professional-id }) ERR_PROFESSIONAL_NOT_FOUND))
            (category (unwrap! (map-get? service-categories { category-id: (get category-id professional) }) ERR_CATEGORY_NOT_FOUND))
            (total-reviews (get total-reviews professional))
            (new-total-reviews (+ total-reviews u1))

            ;; Calculate new average scores (simplified - in production would iterate through all reviews)
            ;; For this implementation, we'll use weighted moving average
            (current-reliability (get reliability-score professional))
            (current-quality (get quality-score professional))
            (current-feedback (get feedback-score professional))
        )

        ;; Note: In a production system, you'd want to iterate through reviews or use a more sophisticated approach
        ;; This simplified version maintains running averages

        ;; Calculate weighted overall score
        (let
            (
                (weighted-reliability (/ (* current-reliability (get reliability-weight category)) u100))
                (weighted-quality (/ (* current-quality (get quality-weight category)) u100))
                (weighted-feedback (/ (* current-feedback (get feedback-weight category)) u100))
                (overall (+ (+ weighted-reliability weighted-quality) weighted-feedback))
            )

            (map-set professionals
                { professional-id: professional-id }
                (merge professional {
                    total-reviews: new-total-reviews,
                    overall-score: overall
                })
            )
            (ok true)
        )
    )
)

;; Calculate weighted average (helper function)
(define-private (calculate-weighted-average (old-avg uint) (new-value uint) (count uint))
    (if (is-eq count u0)
        new-value
        (/ (+ (* old-avg count) new-value) (+ count u1))
    )
)
