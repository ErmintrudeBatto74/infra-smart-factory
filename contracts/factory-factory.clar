;; Factory Factory Contract
;; Factory for deploying new instances and registries for factory

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-template (err u104))
(define-constant err-deployment-failed (err u105))
(define-constant err-inactive-template (err u106))

;; Data Variables
(define-data-var instance-nonce uint u0)
(define-data-var template-nonce uint u0)
(define-data-var registry-active bool true)

;; Data Maps
(define-map templates
  { template-id: uint }
  {
    name: (string-ascii 50),
    creator: principal,
    config-hash: (buff 32),
    active: bool,
    created-at: uint
  }
)

(define-map instances
  { instance-id: uint }
  {
    template-id: uint,
    owner: principal,
    deployer: principal,
    deployed-at: uint,
    config-hash: (buff 32),
    active: bool
  }
)

(define-map registry
  { registry-key: (buff 32) }
  {
    instance-id: uint,
    registered-at: uint,
    verified: bool
  }
)

(define-map owner-instances
  { owner: principal, index: uint }
  { instance-id: uint }
)

(define-map owner-instance-count
  { owner: principal }
  { count: uint }
)

(define-map deployers
  { deployer: principal }
  { authorized: bool, added-at: uint }
)

;; Read-only functions
(define-read-only (get-template (template-id uint))
  (map-get? templates { template-id: template-id })
)

(define-read-only (get-instance (instance-id uint))
  (map-get? instances { instance-id: instance-id })
)

(define-read-only (get-registry-entry (registry-key (buff 32)))
  (map-get? registry { registry-key: registry-key })
)

(define-read-only (is-deployer (deployer principal))
  (default-to false
    (get authorized (map-get? deployers { deployer: deployer }))
  )
)

(define-read-only (is-template-active (template-id uint))
  (default-to false
    (get active (map-get? templates { template-id: template-id }))
  )
)

(define-read-only (get-owner-instance-count (owner principal))
  (default-to u0
    (get count (map-get? owner-instance-count { owner: owner }))
  )
)

(define-read-only (get-owner-instance (owner principal) (index uint))
  (map-get? owner-instances { owner: owner, index: index })
)

(define-read-only (is-registry-active)
  (var-get registry-active)
)

(define-read-only (get-instance-nonce)
  (var-get instance-nonce)
)

(define-read-only (get-template-nonce)
  (var-get template-nonce)
)

;; Private functions
(define-private (increment-instance-nonce)
  (let ((current (var-get instance-nonce)))
    (var-set instance-nonce (+ current u1))
    current
  )
)

(define-private (increment-template-nonce)
  (let ((current (var-get template-nonce)))
    (var-set template-nonce (+ current u1))
    current
  )
)

;; Public functions
(define-public (create-template (name (string-ascii 50)) (config-hash (buff 32)))
  (let
    (
      (template-id (increment-template-nonce))
    )
    (asserts! (var-get registry-active) err-unauthorized)
    (asserts! (is-deployer tx-sender) err-unauthorized)
    
    (map-set templates
      { template-id: template-id }
      {
        name: name,
        creator: tx-sender,
        config-hash: config-hash,
        active: true,
        created-at: burn-block-height
      }
    )
    
    (ok template-id)
  )
)

(define-public (deploy-instance (template-id uint) (config-hash (buff 32)))
  (let
    (
      (instance-id (increment-instance-nonce))
      (template-data (unwrap! (get-template template-id) err-not-found))
      (owner-count (get-owner-instance-count tx-sender))
    )
    (asserts! (var-get registry-active) err-unauthorized)
    (asserts! (get active template-data) err-inactive-template)
    
    (map-set instances
      { instance-id: instance-id }
      {
        template-id: template-id,
        owner: tx-sender,
        deployer: tx-sender,
        deployed-at: burn-block-height,
        config-hash: config-hash,
        active: true
      }
    )
    
    ;; Track owner instances
    (map-set owner-instances
      { owner: tx-sender, index: owner-count }
      { instance-id: instance-id }
    )
    
    (map-set owner-instance-count
      { owner: tx-sender }
      { count: (+ owner-count u1) }
    )
    
    (ok instance-id)
  )
)

(define-public (register-instance (registry-key (buff 32)) (instance-id uint))
  (let
    (
      (instance-data (unwrap! (get-instance instance-id) err-not-found))
    )
    (asserts! (var-get registry-active) err-unauthorized)
    (asserts!
      (or
        (is-eq tx-sender (get owner instance-data))
        (is-eq tx-sender contract-owner)
      )
      err-unauthorized
    )
    (asserts! (is-none (get-registry-entry registry-key)) err-already-exists)
    
    (map-set registry
      { registry-key: registry-key }
      {
        instance-id: instance-id,
        registered-at: burn-block-height,
        verified: false
      }
    )
    
    (ok true)
  )
)

(define-public (verify-registry-entry (registry-key (buff 32)))
  (let
    (
      (registry-data (unwrap! (get-registry-entry registry-key) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set registry
      { registry-key: registry-key }
      (merge registry-data { verified: true })
    )
    
    (ok true)
  )
)

(define-public (deactivate-template (template-id uint))
  (let
    (
      (template-data (unwrap! (get-template template-id) err-not-found))
    )
    (asserts!
      (or
        (is-eq tx-sender (get creator template-data))
        (is-eq tx-sender contract-owner)
      )
      err-unauthorized
    )
    
    (map-set templates
      { template-id: template-id }
      (merge template-data { active: false })
    )
    
    (ok true)
  )
)

(define-public (deactivate-instance (instance-id uint))
  (let
    (
      (instance-data (unwrap! (get-instance instance-id) err-not-found))
    )
    (asserts!
      (or
        (is-eq tx-sender (get owner instance-data))
        (is-eq tx-sender contract-owner)
      )
      err-unauthorized
    )
    
    (map-set instances
      { instance-id: instance-id }
      (merge instance-data { active: false })
    )
    
    (ok true)
  )
)

(define-public (add-deployer (deployer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set deployers
      { deployer: deployer }
      { authorized: true, added-at: burn-block-height }
    )
    
    (ok true)
  )
)

(define-public (remove-deployer (deployer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set deployers
      { deployer: deployer }
      { authorized: false, added-at: burn-block-height }
    )
    
    (ok true)
  )
)

(define-public (toggle-registry)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set registry-active (not (var-get registry-active)))
    (ok (var-get registry-active))
  )
)

;; title: factory-factory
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

