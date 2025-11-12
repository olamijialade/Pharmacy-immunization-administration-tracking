;; Immunization Coordinator
;; Public health platform for vaccine administration tracking and registry reporting

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-expired-vaccine (err u103))
(define-constant err-insufficient-stock (err u104))
(define-constant err-invalid-dose (err u105))

;; Data Variables
(define-data-var total-vaccinations uint u0)
(define-data-var total-registry-reports uint u0)
(define-data-var total-adverse-events uint u0)
(define-data-var immunization-rate uint u0)

;; Data Maps

;; Patient Records
(define-map patients
    { patient-id: principal }
    {
        patient-name: (string-utf8 100),
        date-of-birth: uint,
        contact-info: (string-utf8 100),
        consent-given: bool,
        vfc-eligible: bool,
        total-immunizations: uint
    }
)

;; Vaccination Records
(define-map vaccinations
    { vaccination-id: uint }
    {
        patient-id: principal,
        vaccine-name: (string-utf8 100),
        vaccine-ndc: (string-utf8 50),
        lot-number: (string-utf8 50),
        expiration-date: uint,
        dose-number: uint,
        total-doses-in-series: uint,
        administration-date: uint,
        administration-site: (string-utf8 50),
        administration-route: (string-utf8 50),
        pharmacist: principal,
        pharmacist-license: (string-utf8 50),
        vis-provided: bool
    }
)

;; Registry Reports
(define-map registry-reports
    { report-id: uint }
    {
        vaccination-id: uint,
        registry-type: (string-utf8 50), ;; "state-iis", "cdc", "both"
        report-date: uint,
        hl7-message-id: (string-utf8 100),
        acknowledgment-received: bool,
        acknowledgment-date: uint
    }
)

;; Adverse Events
(define-map adverse-events
    { event-id: uint }
    {
        vaccination-id: uint,
        patient-id: principal,
        event-description: (string-utf8 200),
        severity: (string-utf8 20), ;; "mild", "moderate", "severe"
        onset-date: uint,
        reported-to-vaers: bool,
        vaers-id: (string-utf8 50),
        outcome: (string-utf8 100),
        follow-up-required: bool
    }
)

;; Vaccine Inventory
(define-map vaccine-inventory
    { vaccine-ndc: (string-utf8 50) }
    {
        vaccine-name: (string-utf8 100),
        manufacturer: (string-utf8 100),
        current-stock: uint,
        minimum-stock: uint,
        cold-chain-compliant: bool,
        storage-temp-min: int,
        storage-temp-max: int,
        last-temperature-check: uint
    }
)

;; Vaccine Lots
(define-map vaccine-lots
    { lot-number: (string-utf8 50) }
    {
        vaccine-ndc: (string-utf8 50),
        expiration-date: uint,
        doses-available: uint,
        is-expired: bool,
        wastage-count: uint,
        wastage-reason: (string-utf8 100)
    }
)

;; Access Control
(define-map authorized-pharmacists { pharmacist: principal } { license-number: (string-utf8 50), authorized: bool })
(define-map pharmacy-managers { manager: principal } { pharmacy-id: (string-utf8 50), authorized: bool })

;; Read-only functions

(define-read-only (get-patient (patient-id principal))
    (ok (map-get? patients { patient-id: patient-id }))
)

(define-read-only (get-vaccination (vaccination-id uint))
    (ok (map-get? vaccinations { vaccination-id: vaccination-id }))
)

(define-read-only (get-registry-report (report-id uint))
    (ok (map-get? registry-reports { report-id: report-id }))
)

(define-read-only (get-adverse-event (event-id uint))
    (ok (map-get? adverse-events { event-id: event-id }))
)

(define-read-only (get-vaccine-inventory (vaccine-ndc (string-utf8 50)))
    (ok (map-get? vaccine-inventory { vaccine-ndc: vaccine-ndc }))
)

(define-read-only (get-vaccine-lot (lot-number (string-utf8 50)))
    (ok (map-get? vaccine-lots { lot-number: lot-number }))
)

(define-read-only (is-authorized-pharmacist (pharmacist principal))
    (default-to false (get authorized (map-get? authorized-pharmacists { pharmacist: pharmacist })))
)

(define-read-only (get-total-vaccinations)
    (ok (var-get total-vaccinations))
)

;; Public functions

;; Register Patient
(define-public (register-patient
    (patient-id principal)
    (patient-name (string-utf8 100))
    (date-of-birth uint)
    (contact-info (string-utf8 100))
    (vfc-eligible bool))
    (begin
        (asserts! (or (is-eq tx-sender contract-owner) (is-authorized-pharmacist tx-sender)) err-unauthorized)
        (ok (map-set patients
            { patient-id: patient-id }
            {
                patient-name: patient-name,
                date-of-birth: date-of-birth,
                contact-info: contact-info,
                consent-given: false,
                vfc-eligible: vfc-eligible,
                total-immunizations: u0
            }
        ))
    )
)

;; Record Vaccination
(define-public (record-vaccination
    (patient-id principal)
    (vaccine-name (string-utf8 100))
    (vaccine-ndc (string-utf8 50))
    (lot-number (string-utf8 50))
    (dose-number uint)
    (total-doses-in-series uint)
    (administration-site (string-utf8 50))
    (administration-route (string-utf8 50))
    (pharmacist-license (string-utf8 50)))
    (let
        (
            (vaccination-id (var-get total-vaccinations))
            (patient-data (unwrap! (map-get? patients { patient-id: patient-id }) err-not-found))
            (lot-data (unwrap! (map-get? vaccine-lots { lot-number: lot-number }) err-not-found))
            (inventory-data (unwrap! (map-get? vaccine-inventory { vaccine-ndc: vaccine-ndc }) err-not-found))
        )
        (asserts! (is-authorized-pharmacist tx-sender) err-unauthorized)
        (asserts! (not (get is-expired lot-data)) err-expired-vaccine)
        (asserts! (> (get doses-available lot-data) u0) err-insufficient-stock)
        (asserts! (<= dose-number total-doses-in-series) err-invalid-dose)
        
        (map-set vaccinations
            { vaccination-id: vaccination-id }
            {
                patient-id: patient-id,
                vaccine-name: vaccine-name,
                vaccine-ndc: vaccine-ndc,
                lot-number: lot-number,
                expiration-date: (get expiration-date lot-data),
                dose-number: dose-number,
                total-doses-in-series: total-doses-in-series,
                administration-date: stacks-block-height,
                administration-site: administration-site,
                administration-route: administration-route,
                pharmacist: tx-sender,
                pharmacist-license: pharmacist-license,
                vis-provided: true
            }
        )
        
        (map-set vaccine-lots
            { lot-number: lot-number }
            (merge lot-data { doses-available: (- (get doses-available lot-data) u1) })
        )
        
        (map-set vaccine-inventory
            { vaccine-ndc: vaccine-ndc }
            (merge inventory-data { current-stock: (- (get current-stock inventory-data) u1) })
        )
        
        (map-set patients
            { patient-id: patient-id }
            (merge patient-data { total-immunizations: (+ (get total-immunizations patient-data) u1) })
        )
        
        (var-set total-vaccinations (+ vaccination-id u1))
        (ok vaccination-id)
    )
)

;; Report to Registry
(define-public (report-to-registry
    (vaccination-id uint)
    (registry-type (string-utf8 50))
    (hl7-message-id (string-utf8 100)))
    (let
        (
            (report-id (var-get total-registry-reports))
            (vaccination-data (unwrap! (map-get? vaccinations { vaccination-id: vaccination-id }) err-not-found))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-authorized-pharmacist tx-sender)) err-unauthorized)
        (map-set registry-reports
            { report-id: report-id }
            {
                vaccination-id: vaccination-id,
                registry-type: registry-type,
                report-date: stacks-block-height,
                hl7-message-id: hl7-message-id,
                acknowledgment-received: false,
                acknowledgment-date: u0
            }
        )
        (var-set total-registry-reports (+ report-id u1))
        (ok report-id)
    )
)

;; Document Adverse Event
(define-public (document-adverse-event
    (vaccination-id uint)
    (event-description (string-utf8 200))
    (severity (string-utf8 20))
    (vaers-id (string-utf8 50)))
    (let
        (
            (event-id (var-get total-adverse-events))
            (vaccination-data (unwrap! (map-get? vaccinations { vaccination-id: vaccination-id }) err-not-found))
        )
        (asserts! (is-authorized-pharmacist tx-sender) err-unauthorized)
        (map-set adverse-events
            { event-id: event-id }
            {
                vaccination-id: vaccination-id,
                patient-id: (get patient-id vaccination-data),
                event-description: event-description,
                severity: severity,
                onset-date: stacks-block-height,
                reported-to-vaers: true,
                vaers-id: vaers-id,
                outcome: u"",
                follow-up-required: true
            }
        )
        (var-set total-adverse-events (+ event-id u1))
        (ok event-id)
    )
)

;; Update Inventory
(define-public (update-inventory
    (vaccine-ndc (string-utf8 50))
    (current-stock uint)
    (cold-chain-compliant bool))
    (let
        (
            (inventory-data (unwrap! (map-get? vaccine-inventory { vaccine-ndc: vaccine-ndc }) err-not-found))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-some (map-get? pharmacy-managers { manager: tx-sender }))) err-unauthorized)
        (ok (map-set vaccine-inventory
            { vaccine-ndc: vaccine-ndc }
            (merge inventory-data {
                current-stock: current-stock,
                cold-chain-compliant: cold-chain-compliant,
                last-temperature-check: stacks-block-height
            })
        ))
    )
)

;; Administrative functions

(define-public (add-pharmacist (pharmacist principal) (license-number (string-utf8 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-pharmacists { pharmacist: pharmacist } { license-number: license-number, authorized: true }))
    )
)

(define-public (add-pharmacy-manager (manager principal) (pharmacy-id (string-utf8 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set pharmacy-managers { manager: manager } { pharmacy-id: pharmacy-id, authorized: true }))
    )
)

(define-public (register-vaccine
    (vaccine-ndc (string-utf8 50))
    (vaccine-name (string-utf8 100))
    (manufacturer (string-utf8 100))
    (minimum-stock uint))
    (begin
        (asserts! (or (is-eq tx-sender contract-owner) (is-some (map-get? pharmacy-managers { manager: tx-sender }))) err-unauthorized)
        (ok (map-set vaccine-inventory
            { vaccine-ndc: vaccine-ndc }
            {
                vaccine-name: vaccine-name,
                manufacturer: manufacturer,
                current-stock: u0,
                minimum-stock: minimum-stock,
                cold-chain-compliant: true,
                storage-temp-min: 2,
                storage-temp-max: 8,
                last-temperature-check: stacks-block-height
            }
        ))
    )
)

