# Pharmacy Immunization Administration Tracking

A blockchain-based public health platform for documenting vaccine administration, reporting to state immunization registries, managing adverse events, tracking inventory, and promoting immunization access through community pharmacies.

## Overview

This system enables pharmacies to maintain comprehensive, HIPAA-compliant immunization records while supporting public health initiatives through automated reporting to state registries (IIS), CDC monitoring, and adverse event tracking via VAERS. The platform leverages blockchain technology for immutable vaccine administration records and secure data sharing.

## Core Features

### Vaccine Administration
- Document all immunizations given at pharmacy
- Record vaccine type, lot number, expiration date
- Track administration site, route, and dose
- Capture pharmacist credentials
- Support multi-dose vaccine series tracking

### Registry Reporting  
- Automatically report to state immunization information systems
- Submit data to CDC for national monitoring
- Support HL7 v2.5.1 messaging standards
- Track reporting acknowledgments
- Maintain bidirectional data exchange

### Adverse Event Management
- Document adverse reactions (AEFI)
- Report to VAERS (Vaccine Adverse Event Reporting System)
- Track event severity and outcomes
- Monitor patient follow-up
- Support FDA safety surveillance

### Inventory Control
- Track vaccine stock levels by NDC
- Monitor cold chain compliance
- Alert for expiring vaccines
- Record wastage and reasons
- Support ordering workflows

### Patient Access
- Promote immunization availability
- Track appointment scheduling
- Record informed consent
- Provide VIS (Vaccine Information Statements)
- Generate vaccination cards

## Smart Contract: Immunization Coordinator

**Data Structures:**
- `vaccinations`: Complete administration records
- `registry-reports`: IIS/CDC submissions
- `adverse-events`: VAERS reports and tracking
- `inventory`: Vaccine stock and cold chain data
- `patient-records`: Immunization history

**Key Functions:**
- `record-vaccination`: Document administration
- `report-to-registry`: Submit to state IIS
- `document-adverse-event`: VAERS reporting
- `track-inventory`: Manage vaccine stock
- `generate-compliance-report`: Public health metrics

## Regulatory Compliance
- CDC Immunization Program requirements
- State pharmacy immunization laws
- HIPAA Privacy and Security Rules
- VAERS reporting mandates
- VFC (Vaccines for Children) program

## Getting Started

```bash
git clone https://github.com/olamijiAlade/Pharmacy-immunization-administration-tracking.git
cd Pharmacy-immunization-administration-tracking
clarinet check
clarinet test
```

## License
MIT License
