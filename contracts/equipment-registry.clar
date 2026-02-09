;; Hospital Equipment Lending Registry Smart Contract
;; Manages medical equipment sharing between healthcare facilities

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-equipment-not-found (err u102))
(define-constant err-equipment-unavailable (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-loan-not-found (err u105))
(define-constant err-loan-already-exists (err u106))
(define-constant err-already-returned (err u107))
(define-constant err-not-borrower (err u108))
(define-constant err-invalid-condition (err u109))
(define-constant err-maintenance-not-found (err u110))
(define-constant err-hospital-not-registered (err u111))
(define-constant err-already-registered (err u112))
(define-constant err-invalid-duration (err u113))

;; Equipment status types
(define-constant status-available u1)
(define-constant status-on-loan u2)
(define-constant status-maintenance u3)
(define-constant status-retired u4)

;; Equipment condition ratings
(define-constant condition-excellent u5)
(define-constant condition-good u4)
(define-constant condition-fair u3)
(define-constant condition-poor u2)
(define-constant condition-damaged u1)

;; Loan status types
(define-constant loan-pending u1)
(define-constant loan-approved u2)
(define-constant loan-active u3)
(define-constant loan-returned u4)
(define-constant loan-overdue u5)
(define-constant loan-rejected u6)

;; Data Variables
(define-data-var equipment-counter uint u0)
(define-data-var loan-counter uint u0)
(define-data-var maintenance-counter uint u0)
(define-data-var hospital-counter uint u0)

;; Data Maps

;; Hospital registry
(define-map hospitals
  principal
  {
    name: (string-ascii 100),
    location: (string-ascii 150),
    registered-at: uint,
    active: bool,
    total-equipment: uint,
    total-loans-given: uint,
    total-loans-received: uint
  }
)

;; Equipment registry
(define-map equipment
  uint
  {
    owner: principal,
    name: (string-ascii 100),
    category: (string-ascii 50),
    model: (string-ascii 100),
    serial-number: (string-ascii 50),
    purchase-date: uint,
    status: uint,
    condition: uint,
    current-location: principal,
    available-for-lending: bool,
    total-loans: uint,
    last-maintenance: uint,
    next-maintenance-due: uint
  }
)

;; Loan records
(define-map loans
  uint
  {
    equipment-id: uint,
    lender: principal,
    borrower: principal,
    requested-at: uint,
    approved-at: uint,
    loan-start: uint,
    loan-end: uint,
    expected-return: uint,
    actual-return: uint,
    status: uint,
    condition-at-loan: uint,
    condition-at-return: uint,
    notes: (string-ascii 200)
  }
)

;; Maintenance records
(define-map maintenance-records
  uint
  {
    equipment-id: uint,
    performed-by: principal,
    maintenance-date: uint,
    maintenance-type: (string-ascii 50),
    description: (string-ascii 300),
    cost: uint,
    condition-before: uint,
    condition-after: uint,
    next-service-due: uint
  }
)

;; Equipment to active loan mapping
(define-map equipment-active-loan
  uint
  uint
)

;; Hospital administrator mapping
(define-map hospital-admins
  { hospital: principal, admin: principal }
  bool
)

;; Read-only functions

(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment equipment-id)
)

(define-read-only (get-loan (loan-id uint))
  (map-get? loans loan-id)
)

(define-read-only (get-hospital (hospital principal))
  (map-get? hospitals hospital)
)

(define-read-only (get-maintenance-record (record-id uint))
  (map-get? maintenance-records record-id)
)

(define-read-only (get-active-loan-for-equipment (equipment-id uint))
  (map-get? equipment-active-loan equipment-id)
)

(define-read-only (is-hospital-admin (hospital principal) (admin principal))
  (default-to false (map-get? hospital-admins { hospital: hospital, admin: admin }))
)

(define-read-only (get-equipment-counter)
  (var-get equipment-counter)
)

(define-read-only (get-loan-counter)
  (var-get loan-counter)
)

(define-read-only (get-maintenance-counter)
  (var-get maintenance-counter)
)

(define-read-only (get-hospital-counter)
  (var-get hospital-counter)
)

(define-read-only (is-equipment-available (equipment-id uint))
  (match (map-get? equipment equipment-id)
    equip (and 
            (get available-for-lending equip)
            (is-eq (get status equip) status-available)
          )
    false
  )
)

;; Public functions

;; Register a hospital
(define-public (register-hospital (name (string-ascii 100)) (location (string-ascii 150)))
  (let
    (
      (hospital tx-sender)
    )
    (asserts! (is-none (map-get? hospitals hospital)) err-already-registered)
    (map-set hospitals hospital
      {
        name: name,
        location: location,
        registered-at: stacks-block-height,
        active: true,
        total-equipment: u0,
        total-loans-given: u0,
        total-loans-received: u0
      }
    )
    (var-set hospital-counter (+ (var-get hospital-counter) u1))
    (ok true)
  )
)

;; Add hospital administrator
(define-public (add-hospital-admin (admin principal))
  (let
    (
      (hospital tx-sender)
    )
    (asserts! (is-some (map-get? hospitals hospital)) err-hospital-not-registered)
    (map-set hospital-admins { hospital: hospital, admin: admin } true)
    (ok true)
  )
)

;; Register new equipment
(define-public (register-equipment 
    (name (string-ascii 100))
    (category (string-ascii 50))
    (model (string-ascii 100))
    (serial-number (string-ascii 50))
    (purchase-date uint)
    (condition uint)
  )
  (let
    (
      (equipment-id (+ (var-get equipment-counter) u1))
      (owner tx-sender)
    )
    (asserts! (is-some (map-get? hospitals owner)) err-hospital-not-registered)
    (asserts! (and (>= condition condition-damaged) (<= condition condition-excellent)) err-invalid-condition)
    (map-set equipment equipment-id
      {
        owner: owner,
        name: name,
        category: category,
        model: model,
        serial-number: serial-number,
        purchase-date: purchase-date,
        status: status-available,
        condition: condition,
        current-location: owner,
        available-for-lending: true,
        total-loans: u0,
        last-maintenance: stacks-block-height,
        next-maintenance-due: (+ stacks-block-height u5040)
      }
    )
    (var-set equipment-counter equipment-id)
    (match (map-get? hospitals owner)
      hospital-data
        (map-set hospitals owner
          (merge hospital-data { total-equipment: (+ (get total-equipment hospital-data) u1) })
        )
      false
    )
    (ok equipment-id)
  )
)

;; Update equipment status
(define-public (update-equipment-status (equipment-id uint) (new-status uint))
  (let
    (
      (equip (unwrap! (map-get? equipment equipment-id) err-equipment-not-found))
    )
    (asserts! (is-eq (get owner equip) tx-sender) err-not-authorized)
    (asserts! (and (>= new-status status-available) (<= new-status status-retired)) err-invalid-status)
    (map-set equipment equipment-id
      (merge equip { status: new-status })
    )
    (ok true)
  )
)

;; Toggle equipment lending availability
(define-public (toggle-lending-availability (equipment-id uint))
  (let
    (
      (equip (unwrap! (map-get? equipment equipment-id) err-equipment-not-found))
    )
    (asserts! (is-eq (get owner equip) tx-sender) err-not-authorized)
    (map-set equipment equipment-id
      (merge equip { available-for-lending: (not (get available-for-lending equip)) })
    )
    (ok true)
  )
)

;; Request equipment loan
(define-public (request-loan 
    (equipment-id uint)
    (expected-return-block uint)
    (notes (string-ascii 200))
  )
  (let
    (
      (loan-id (+ (var-get loan-counter) u1))
      (equip (unwrap! (map-get? equipment equipment-id) err-equipment-not-found))
      (borrower tx-sender)
    )
    (asserts! (is-some (map-get? hospitals borrower)) err-hospital-not-registered)
    (asserts! (is-none (map-get? equipment-active-loan equipment-id)) err-loan-already-exists)
    (asserts! (is-equipment-available equipment-id) err-equipment-unavailable)
    (asserts! (> expected-return-block stacks-block-height) err-invalid-duration)
    (asserts! (not (is-eq (get owner equip) borrower)) err-not-authorized)
    (map-set loans loan-id
      {
        equipment-id: equipment-id,
        lender: (get owner equip),
        borrower: borrower,
        requested-at: stacks-block-height,
        approved-at: u0,
        loan-start: u0,
        loan-end: u0,
        expected-return: expected-return-block,
        actual-return: u0,
        status: loan-pending,
        condition-at-loan: (get condition equip),
        condition-at-return: u0,
        notes: notes
      }
    )
    (var-set loan-counter loan-id)
    (ok loan-id)
  )
)

;; Approve loan request
(define-public (approve-loan (loan-id uint))
  (let
    (
      (loan-data (unwrap! (map-get? loans loan-id) err-loan-not-found))
      (equipment-id (get equipment-id loan-data))
      (equip (unwrap! (map-get? equipment equipment-id) err-equipment-not-found))
    )
    (asserts! (is-eq (get lender loan-data) tx-sender) err-not-authorized)
    (asserts! (is-eq (get status loan-data) loan-pending) err-invalid-status)
    (asserts! (is-equipment-available equipment-id) err-equipment-unavailable)
    (map-set loans loan-id
      (merge loan-data 
        {
          status: loan-active,
          approved-at: stacks-block-height,
          loan-start: stacks-block-height
        }
      )
    )
    (map-set equipment equipment-id
      (merge equip 
        {
          status: status-on-loan,
          current-location: (get borrower loan-data),
          total-loans: (+ (get total-loans equip) u1)
        }
      )
    )
    (map-set equipment-active-loan equipment-id loan-id)
    (match (map-get? hospitals (get lender loan-data))
      lender-data
        (map-set hospitals (get lender loan-data)
          (merge lender-data { total-loans-given: (+ (get total-loans-given lender-data) u1) })
        )
      false
    )
    (match (map-get? hospitals (get borrower loan-data))
      borrower-data
        (map-set hospitals (get borrower loan-data)
          (merge borrower-data { total-loans-received: (+ (get total-loans-received borrower-data) u1) })
        )
      false
    )
    (ok true)
  )
)

;; Reject loan request
(define-public (reject-loan (loan-id uint))
  (let
    (
      (loan-data (unwrap! (map-get? loans loan-id) err-loan-not-found))
    )
    (asserts! (is-eq (get lender loan-data) tx-sender) err-not-authorized)
    (asserts! (is-eq (get status loan-data) loan-pending) err-invalid-status)
    (map-set loans loan-id
      (merge loan-data { status: loan-rejected })
    )
    (ok true)
  )
)

;; Return equipment
(define-public (return-equipment 
    (loan-id uint)
    (return-condition uint)
  )
  (let
    (
      (loan-data (unwrap! (map-get? loans loan-id) err-loan-not-found))
      (equipment-id (get equipment-id loan-data))
      (equip (unwrap! (map-get? equipment equipment-id) err-equipment-not-found))
    )
    (asserts! (is-eq (get borrower loan-data) tx-sender) err-not-borrower)
    (asserts! (is-eq (get status loan-data) loan-active) err-already-returned)
    (asserts! (and (>= return-condition condition-damaged) (<= return-condition condition-excellent)) err-invalid-condition)
    (map-set loans loan-id
      (merge loan-data 
        {
          status: loan-returned,
          loan-end: stacks-block-height,
          actual-return: stacks-block-height,
          condition-at-return: return-condition
        }
      )
    )
    (map-set equipment equipment-id
      (merge equip 
        {
          status: status-available,
          current-location: (get owner equip),
          condition: return-condition
        }
      )
    )
    (map-delete equipment-active-loan equipment-id)
    (ok true)
  )
)

;; Mark loan as overdue
(define-public (mark-loan-overdue (loan-id uint))
  (let
    (
      (loan-data (unwrap! (map-get? loans loan-id) err-loan-not-found))
    )
    (asserts! (is-eq (get lender loan-data) tx-sender) err-not-authorized)
    (asserts! (is-eq (get status loan-data) loan-active) err-invalid-status)
    (asserts! (> stacks-block-height (get expected-return loan-data)) err-invalid-status)
    (map-set loans loan-id
      (merge loan-data { status: loan-overdue })
    )
    (ok true)
  )
)

;; Record maintenance
(define-public (record-maintenance
    (equipment-id uint)
    (maintenance-type (string-ascii 50))
    (description (string-ascii 300))
    (cost uint)
    (condition-after uint)
    (next-service-due uint)
  )
  (let
    (
      (record-id (+ (var-get maintenance-counter) u1))
      (equip (unwrap! (map-get? equipment equipment-id) err-equipment-not-found))
    )
    (asserts! (is-eq (get owner equip) tx-sender) err-not-authorized)
    (asserts! (and (>= condition-after condition-damaged) (<= condition-after condition-excellent)) err-invalid-condition)
    (map-set maintenance-records record-id
      {
        equipment-id: equipment-id,
        performed-by: tx-sender,
        maintenance-date: stacks-block-height,
        maintenance-type: maintenance-type,
        description: description,
        cost: cost,
        condition-before: (get condition equip),
        condition-after: condition-after,
        next-service-due: next-service-due
      }
    )
    (map-set equipment equipment-id
      (merge equip 
        {
          condition: condition-after,
          last-maintenance: stacks-block-height,
          next-maintenance-due: next-service-due,
          status: status-available
        }
      )
    )
    (var-set maintenance-counter record-id)
    (ok record-id)
  )
)

;; Update equipment condition
(define-public (update-equipment-condition (equipment-id uint) (new-condition uint))
  (let
    (
      (equip (unwrap! (map-get? equipment equipment-id) err-equipment-not-found))
    )
    (asserts! (is-eq (get owner equip) tx-sender) err-not-authorized)
    (asserts! (and (>= new-condition condition-damaged) (<= new-condition condition-excellent)) err-invalid-condition)
    (map-set equipment equipment-id
      (merge equip { condition: new-condition })
    )
    (ok true)
  )
)

;; Deactivate hospital
(define-public (deactivate-hospital)
  (let
    (
      (hospital tx-sender)
      (hospital-data (unwrap! (map-get? hospitals hospital) err-hospital-not-registered))
    )
    (map-set hospitals hospital
      (merge hospital-data { active: false })
    )
    (ok true)
  )
)

;; Reactivate hospital
(define-public (reactivate-hospital)
  (let
    (
      (hospital tx-sender)
      (hospital-data (unwrap! (map-get? hospitals hospital) err-hospital-not-registered))
    )
    (map-set hospitals hospital
      (merge hospital-data { active: true })
    )
    (ok true)
  )
)

