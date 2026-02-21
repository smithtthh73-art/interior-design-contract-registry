;; title: interior_design_contract_registry
;; version: 1.0.0
;; summary: Smart contract for Interior Design Contract Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var contract-counter uint u0)
(define-data-var owner principal tx-sender)

(define-map design-contracts
  { contract-id: uint }
  {
    designer: principal,
    client: principal,
    project-name: (string-ascii 100),
    budget: uint,
    status: (string-ascii 20),
    created-at: uint,
    completion-date: uint
  }
)

(define-map designer-portfolio
  { designer: principal }
  {
    total-projects: uint,
    rating: uint,
    verified: bool
  }
)

(define-map contract-milestones
  { contract-id: uint, milestone-id: uint }
  {
    description: (string-ascii 200),
    payment-amount: uint,
    completed: bool
  }
)

(define-public (register-design-contract
  (project-name (string-ascii 100))
  (client principal)
  (budget uint)
  (completion-date uint)
)
  (let
    ((new-contract-id (+ (var-get contract-counter) u1)))
    (if (> budget u0)
      (begin
        (map-set design-contracts
          { contract-id: new-contract-id }
          {
            designer: tx-sender,
            client: client,
            project-name: project-name,
            budget: budget,
            status: "pending",
            created-at: burn-block-height,
            completion-date: completion-date
          }
        )
        (var-set contract-counter new-contract-id)
        (ok new-contract-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (update-contract-status
  (contract-id uint)
  (new-status (string-ascii 20))
)
  (let
    ((contract (map-get? design-contracts { contract-id: contract-id })))
    (if (is-none contract)
      (err ERR-NOT-FOUND)
      (if (is-eq (get designer (unwrap! contract (err ERR-NOT-FOUND))) tx-sender)
        (let
          ((current-contract (unwrap! contract (err ERR-NOT-FOUND))))
          (map-set design-contracts
            { contract-id: contract-id }
            (merge current-contract { status: new-status })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-public (add-milestone
  (contract-id uint)
  (milestone-id uint)
  (description (string-ascii 200))
  (payment-amount uint)
)
  (let
    ((contract (map-get? design-contracts { contract-id: contract-id })))
    (if (is-none contract)
      (err ERR-NOT-FOUND)
      (if (is-eq (get designer (unwrap! contract (err ERR-NOT-FOUND))) tx-sender)
        (begin
          (map-set contract-milestones
            { contract-id: contract-id, milestone-id: milestone-id }
            {
              description: description,
              payment-amount: payment-amount,
              completed: false
            }
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    )
  )
)

(define-public (verify-designer (designer principal))
  (if (is-eq tx-sender (var-get owner))
    (let
      ((portfolio (map-get? designer-portfolio { designer: designer })))
      (if (is-some portfolio)
        (begin
          (map-set designer-portfolio
            { designer: designer }
            (merge (unwrap! portfolio (err ERR-NOT-FOUND)) { verified: true })
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-read-only (get-contract (contract-id uint))
  (map-get? design-contracts { contract-id: contract-id })
)

(define-read-only (get-designer-portfolio (designer principal))
  (map-get? designer-portfolio { designer: designer })
)

(define-read-only (get-milestone
  (contract-id uint)
  (milestone-id uint)
)
  (map-get? contract-milestones { contract-id: contract-id, milestone-id: milestone-id })
)
