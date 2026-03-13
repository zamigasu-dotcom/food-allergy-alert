;; Food Allergy Alert System
;; A blockchain-based platform for restaurants to publish verified allergen information

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-restaurant-inactive (err u105))
(define-constant err-item-not-found (err u106))
(define-constant err-invalid-severity (err u107))
(define-constant err-invalid-rating (err u108))

;; Data Variables
(define-data-var restaurant-id-nonce uint u0)
(define-data-var menu-item-id-nonce uint u0)
(define-data-var feedback-id-nonce uint u0)
(define-data-var total-restaurants uint u0)
(define-data-var total-menu-items uint u0)
(define-data-var total-feedback-entries uint u0)

;; Data Maps
(define-map restaurants
  { restaurant-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    location: (string-ascii 150),
    contact-info: (string-ascii 100),
    registered-at: uint,
    last-updated: uint,
    is-active: bool,
    total-items: uint,
    verification-status: bool
  }
)

(define-map restaurant-owners
  { owner: principal }
  { restaurant-id: uint }
)

(define-map menu-items
  { item-id: uint }
  {
    restaurant-id: uint,
    item-name: (string-ascii 100),
    description: (string-ascii 300),
    contains-dairy: bool,
    contains-eggs: bool,
    contains-fish: bool,
    contains-shellfish: bool,
    contains-tree-nuts: bool,
    contains-peanuts: bool,
    contains-wheat: bool,
    contains-soy: bool,
    contains-sesame: bool,
    contains-gluten: bool,
    preparation-notes: (string-ascii 200),
    cross-contamination-risk: uint,
    created-at: uint,
    last-verified: uint,
    is-available: bool
  }
)

(define-map restaurant-menu-items
  { restaurant-id: uint, item-index: uint }
  { item-id: uint }
)

(define-map customer-feedback
  { feedback-id: uint }
  {
    item-id: uint,
    customer: principal,
    rating: uint,
    comment: (string-ascii 250),
    reported-allergen-issue: bool,
    severity-level: uint,
    submitted-at: uint
  }
)

(define-map item-feedback-count
  { item-id: uint }
  { count: uint, total-rating: uint, issue-reports: uint }
)

(define-map allergen-search-index
  { allergen-type: (string-ascii 20), restaurant-id: uint }
  { item-ids: (list 50 uint) }
)

;; Private Functions
(define-private (is-restaurant-owner (restaurant-id uint) (caller principal))
  (match (map-get? restaurants { restaurant-id: restaurant-id })
    restaurant (is-eq (get owner restaurant) caller)
    false
  )
)

(define-private (is-valid-severity (severity uint))
  (and (>= severity u0) (<= severity u5))
)

(define-private (is-valid-rating (rating uint))
  (and (>= rating u1) (<= rating u5))
)

(define-private (is-valid-cross-contamination (risk uint))
  (and (>= risk u0) (<= risk u3))
)

;; Public Functions - Restaurant Management
(define-public (register-restaurant (name (string-ascii 100)) (location (string-ascii 150)) (contact (string-ascii 100)))
  (let
    (
      (new-id (+ (var-get restaurant-id-nonce) u1))
      (existing-restaurant (map-get? restaurant-owners { owner: tx-sender }))
    )
    (asserts! (is-none existing-restaurant) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (> (len location) u0) err-invalid-input)
    
    (map-set restaurants
      { restaurant-id: new-id }
      {
        owner: tx-sender,
        name: name,
        location: location,
        contact-info: contact,
        registered-at: stacks-block-height,
        last-updated: stacks-block-height,
        is-active: true,
        total-items: u0,
        verification-status: false
      }
    )
    
    (map-set restaurant-owners
      { owner: tx-sender }
      { restaurant-id: new-id }
    )
    
    (var-set restaurant-id-nonce new-id)
    (var-set total-restaurants (+ (var-get total-restaurants) u1))
    (ok new-id)
  )
)

(define-public (update-restaurant-info (restaurant-id uint) (name (string-ascii 100)) (location (string-ascii 150)) (contact (string-ascii 100)))
  (let
    (
      (restaurant (unwrap! (map-get? restaurants { restaurant-id: restaurant-id }) err-not-found))
    )
    (asserts! (is-restaurant-owner restaurant-id tx-sender) err-unauthorized)
    (asserts! (> (len name) u0) err-invalid-input)
    
    (map-set restaurants
      { restaurant-id: restaurant-id }
      (merge restaurant {
        name: name,
        location: location,
        contact-info: contact,
        last-updated: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (toggle-restaurant-status (restaurant-id uint))
  (let
    (
      (restaurant (unwrap! (map-get? restaurants { restaurant-id: restaurant-id }) err-not-found))
    )
    (asserts! (is-restaurant-owner restaurant-id tx-sender) err-unauthorized)
    
    (map-set restaurants
      { restaurant-id: restaurant-id }
      (merge restaurant {
        is-active: (not (get is-active restaurant)),
        last-updated: stacks-block-height
      })
    )
    (ok (not (get is-active restaurant)))
  )
)

;; Public Functions - Menu Item Management
(define-public (add-menu-item
    (restaurant-id uint)
    (item-name (string-ascii 100))
    (description (string-ascii 300))
    (dairy bool) (eggs bool) (fish bool) (shellfish bool)
    (tree-nuts bool) (peanuts bool) (wheat bool) (soy bool)
    (sesame bool) (gluten bool)
    (prep-notes (string-ascii 200))
    (contamination-risk uint)
  )
  (let
    (
      (restaurant (unwrap! (map-get? restaurants { restaurant-id: restaurant-id }) err-not-found))
      (new-item-id (+ (var-get menu-item-id-nonce) u1))
      (current-item-count (get total-items restaurant))
    )
    (asserts! (is-restaurant-owner restaurant-id tx-sender) err-unauthorized)
    (asserts! (get is-active restaurant) err-restaurant-inactive)
    (asserts! (> (len item-name) u0) err-invalid-input)
    (asserts! (is-valid-cross-contamination contamination-risk) err-invalid-input)
    
    (map-set menu-items
      { item-id: new-item-id }
      {
        restaurant-id: restaurant-id,
        item-name: item-name,
        description: description,
        contains-dairy: dairy,
        contains-eggs: eggs,
        contains-fish: fish,
        contains-shellfish: shellfish,
        contains-tree-nuts: tree-nuts,
        contains-peanuts: peanuts,
        contains-wheat: wheat,
        contains-soy: soy,
        contains-sesame: sesame,
        contains-gluten: gluten,
        preparation-notes: prep-notes,
        cross-contamination-risk: contamination-risk,
        created-at: stacks-block-height,
        last-verified: stacks-block-height,
        is-available: true
      }
    )
    
    (map-set restaurant-menu-items
      { restaurant-id: restaurant-id, item-index: current-item-count }
      { item-id: new-item-id }
    )
    
    (map-set restaurants
      { restaurant-id: restaurant-id }
      (merge restaurant { total-items: (+ current-item-count u1) })
    )
    
    (map-set item-feedback-count
      { item-id: new-item-id }
      { count: u0, total-rating: u0, issue-reports: u0 }
    )
    
    (var-set menu-item-id-nonce new-item-id)
    (var-set total-menu-items (+ (var-get total-menu-items) u1))
    (ok new-item-id)
  )
)

(define-public (update-menu-item-allergens
    (item-id uint)
    (dairy bool) (eggs bool) (fish bool) (shellfish bool)
    (tree-nuts bool) (peanuts bool) (wheat bool) (soy bool)
    (sesame bool) (gluten bool)
  )
  (let
    (
      (item (unwrap! (map-get? menu-items { item-id: item-id }) err-item-not-found))
      (restaurant-id (get restaurant-id item))
    )
    (asserts! (is-restaurant-owner restaurant-id tx-sender) err-unauthorized)
    
    (map-set menu-items
      { item-id: item-id }
      (merge item {
        contains-dairy: dairy,
        contains-eggs: eggs,
        contains-fish: fish,
        contains-shellfish: shellfish,
        contains-tree-nuts: tree-nuts,
        contains-peanuts: peanuts,
        contains-wheat: wheat,
        contains-soy: soy,
        contains-sesame: sesame,
        contains-gluten: gluten,
        last-verified: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (update-preparation-notes (item-id uint) (prep-notes (string-ascii 200)) (contamination-risk uint))
  (let
    (
      (item (unwrap! (map-get? menu-items { item-id: item-id }) err-item-not-found))
      (restaurant-id (get restaurant-id item))
    )
    (asserts! (is-restaurant-owner restaurant-id tx-sender) err-unauthorized)
    (asserts! (is-valid-cross-contamination contamination-risk) err-invalid-input)
    
    (map-set menu-items
      { item-id: item-id }
      (merge item {
        preparation-notes: prep-notes,
        cross-contamination-risk: contamination-risk,
        last-verified: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (toggle-item-availability (item-id uint))
  (let
    (
      (item (unwrap! (map-get? menu-items { item-id: item-id }) err-item-not-found))
      (restaurant-id (get restaurant-id item))
    )
    (asserts! (is-restaurant-owner restaurant-id tx-sender) err-unauthorized)
    
    (map-set menu-items
      { item-id: item-id }
      (merge item {
        is-available: (not (get is-available item)),
        last-verified: stacks-block-height
      })
    )
    (ok (not (get is-available item)))
  )
)

;; Public Functions - Customer Feedback
(define-public (submit-feedback
    (item-id uint)
    (rating uint)
    (comment (string-ascii 250))
    (has-allergen-issue bool)
    (severity uint)
  )
  (let
    (
      (item (unwrap! (map-get? menu-items { item-id: item-id }) err-item-not-found))
      (feedback-stats (default-to { count: u0, total-rating: u0, issue-reports: u0 }
                                   (map-get? item-feedback-count { item-id: item-id })))
      (new-feedback-id (+ (var-get feedback-id-nonce) u1))
    )
    (asserts! (is-valid-rating rating) err-invalid-rating)
    (asserts! (is-valid-severity severity) err-invalid-severity)
    
    (map-set customer-feedback
      { feedback-id: new-feedback-id }
      {
        item-id: item-id,
        customer: tx-sender,
        rating: rating,
        comment: comment,
        reported-allergen-issue: has-allergen-issue,
        severity-level: severity,
        submitted-at: stacks-block-height
      }
    )
    
    (map-set item-feedback-count
      { item-id: item-id }
      {
        count: (+ (get count feedback-stats) u1),
        total-rating: (+ (get total-rating feedback-stats) rating),
        issue-reports: (if has-allergen-issue
                          (+ (get issue-reports feedback-stats) u1)
                          (get issue-reports feedback-stats))
      }
    )
    
    (var-set feedback-id-nonce new-feedback-id)
    (var-set total-feedback-entries (+ (var-get total-feedback-entries) u1))
    (ok new-feedback-id)
  )
)

;; Read-only Functions
(define-read-only (get-restaurant (restaurant-id uint))
  (ok (unwrap! (map-get? restaurants { restaurant-id: restaurant-id }) err-not-found))
)

(define-read-only (get-restaurant-by-owner (owner principal))
  (match (map-get? restaurant-owners { owner: owner })
    restaurant-info (ok (unwrap! (map-get? restaurants { restaurant-id: (get restaurant-id restaurant-info) }) err-not-found))
    err-not-found
  )
)

(define-read-only (get-menu-item (item-id uint))
  (ok (unwrap! (map-get? menu-items { item-id: item-id }) err-item-not-found))
)

(define-read-only (get-restaurant-menu-item (restaurant-id uint) (item-index uint))
  (match (map-get? restaurant-menu-items { restaurant-id: restaurant-id, item-index: item-index })
    item-ref (ok (unwrap! (map-get? menu-items { item-id: (get item-id item-ref) }) err-item-not-found))
    err-not-found
  )
)

(define-read-only (get-item-feedback-stats (item-id uint))
  (ok (default-to { count: u0, total-rating: u0, issue-reports: u0 }
                  (map-get? item-feedback-count { item-id: item-id })))
)

(define-read-only (get-feedback (feedback-id uint))
  (ok (unwrap! (map-get? customer-feedback { feedback-id: feedback-id }) err-not-found))
)

(define-read-only (get-item-average-rating (item-id uint))
  (let
    (
      (stats (default-to { count: u0, total-rating: u0, issue-reports: u0 }
                         (map-get? item-feedback-count { item-id: item-id })))
    )
    (if (> (get count stats) u0)
      (ok (/ (get total-rating stats) (get count stats)))
      (ok u0)
    )
  )
)

(define-read-only (check-allergen-presence (item-id uint) (allergen (string-ascii 20)))
  (let
    (
      (item (unwrap! (map-get? menu-items { item-id: item-id }) err-item-not-found))
    )
    (ok
      (if (is-eq allergen "dairy")
        (get contains-dairy item)
        (if (is-eq allergen "eggs")
          (get contains-eggs item)
          (if (is-eq allergen "fish")
            (get contains-fish item)
            (if (is-eq allergen "shellfish")
              (get contains-shellfish item)
              (if (is-eq allergen "tree-nuts")
                (get contains-tree-nuts item)
                (if (is-eq allergen "peanuts")
                  (get contains-peanuts item)
                  (if (is-eq allergen "wheat")
                    (get contains-wheat item)
                    (if (is-eq allergen "soy")
                      (get contains-soy item)
                      (if (is-eq allergen "sesame")
                        (get contains-sesame item)
                        (if (is-eq allergen "gluten")
                          (get contains-gluten item)
                          false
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

(define-read-only (get-total-restaurants)
  (ok (var-get total-restaurants))
)

(define-read-only (get-total-menu-items)
  (ok (var-get total-menu-items))
)

(define-read-only (get-total-feedback)
  (ok (var-get total-feedback-entries))
)

(define-read-only (is-item-safe-for-allergen (item-id uint) (allergen (string-ascii 20)))
  (let
    (
      (has-allergen (unwrap! (check-allergen-presence item-id allergen) err-item-not-found))
    )
    (ok (not has-allergen))
  )
)

(define-read-only (get-cross-contamination-risk (item-id uint))
  (let
    (
      (item (unwrap! (map-get? menu-items { item-id: item-id }) err-item-not-found))
    )
    (ok (get cross-contamination-risk item))
  )
)

;; title: allergen-registry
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

