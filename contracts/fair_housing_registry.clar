;; title: fair_housing_registry
;; version: 1.0.0
;; summary: Smart contract for Fair Housing Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)
(define-constant CONTRACT-OWNER tx-sender)

(define-map properties
  { property-id: uint }
  {
    address: (string-ascii 100),
    owner: principal,
    compliance-status: (string-ascii 20),
    last-inspection: uint,
    violations: uint
  }
)

(define-map complaints
  { complaint-id: uint }
  {
    property-id: uint,
    complainant: principal,
    violation-type: (string-ascii 50),
    filed-at: uint,
    status: (string-ascii 15)
  }
)

(define-map inspectors
  { inspector-id: uint }
  {
    name: (string-ascii 50),
    license: (string-ascii 30),
    approved: bool,
    approval-date: uint
  }
)

(define-data-var next-property-id uint u1)
(define-data-var next-complaint-id uint u1)
(define-data-var next-inspector-id uint u1)

(define-public (register-property (address (string-ascii 100)))
  (let ((prop-id (var-get next-property-id)))
    (map-set properties
      { property-id: prop-id }
      {
        address: address,
        owner: tx-sender,
        compliance-status: "pending",
        last-inspection: burn-block-height,
        violations: u0
      }
    )
    (var-set next-property-id (+ prop-id u1))
    (ok prop-id)
  )
)

(define-public (file-complaint (property-id uint) (violation-type (string-ascii 50)))
  (let ((complaint-id (var-get next-complaint-id)))
    (match (map-get? properties { property-id: property-id })
      property
      (begin
        (map-set complaints
          { complaint-id: complaint-id }
          {
            property-id: property-id,
            complainant: tx-sender,
            violation-type: violation-type,
            filed-at: burn-block-height,
            status: "open"
          }
        )
        (var-set next-complaint-id (+ complaint-id u1))
        (ok complaint-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (approve-inspector (inspector-id uint) (name (string-ascii 50)) (license (string-ascii 30)))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (begin
      (map-set inspectors
        { inspector-id: inspector-id }
        {
          name: name,
          license: license,
          approved: true,
          approval-date: burn-block-height
        }
      )
      (ok true)
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-public (update-compliance-status (property-id uint) (status (string-ascii 20)))
  (match (map-get? properties { property-id: property-id })
    property
    (if (is-eq (get owner property) tx-sender)
      (begin
        (map-set properties
          { property-id: property-id }
          (merge property { compliance-status: status })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (close-complaint (complaint-id uint))
  (match (map-get? complaints { complaint-id: complaint-id })
    complaint
    (if (is-eq (get complainant complaint) tx-sender)
      (begin
        (map-set complaints
          { complaint-id: complaint-id }
          (merge complaint { status: "closed" })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-property (property-id uint))
  (map-get? properties { property-id: property-id })
)

(define-read-only (get-complaint (complaint-id uint))
  (map-get? complaints { complaint-id: complaint-id })
)

(define-read-only (get-inspector (inspector-id uint))
  (map-get? inspectors { inspector-id: inspector-id })
)
