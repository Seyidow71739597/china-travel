# Satın alma modülü — kullanıcının özgün isteği (2026-12-11)

> Bu dosya kullanıcının yapıştırdığı isteğin değiştirilmemiş kopyasıdır; tasarım değil.
> Uygulamaya başlamadan önce okunmalı, ardından tasarım (brainstorming) ve aşama planı yapılmalı.
> Not: CLAUDE.md'deki bazı kararlarla çakışıyor (ör. «dışa/içe aktarma yok»); başlamadan önce
> kullanıcıyla netleştirilip CLAUDE.md güncellenmeli.

---

# CHINA TRAVEL
# PROCUREMENT & SUPPLIER EVALUATION MANAGEMENT SYSTEM

## COMPLETE DEVELOPMENT SPECIFICATION — FINAL ARCHITECTURE

Act as a senior Flutter software architect, senior mobile developer, procurement management system designer and data management engineer.

Your task is to implement a professional Procurement and Supplier Evaluation Management Module inside the existing China Travel Android application.

This module will be used by one company to manage purchasing projects, production lines, suppliers, technical questionnaires, quotations, evaluations and final supplier selection.

This is NOT a separate application.

Integrate it into the current China Travel Flutter project without breaking existing functionality.

Before coding, inspect the existing source code, local data models, question categories, question library, document library, photo storage and navigation.

Do not duplicate existing systems when they can be reused.

---

# 1. COMPANY WORKSPACE

The application will be used by one company.

Create a company workspace profile that can contain:

- Company name.
- Company logo.
- Company address.
- Contact information.
- Website.
- Optional company description.

These details can be used in exported Word, Excel and PowerPoint reports.

This is not a multi-company SaaS system.

There is no requirement for multiple company accounts or user logins.

The application remains a local-first, single-user Android application.

All purchasing information is stored on the device.

---

# 2. MULTIPLE PROCUREMENT PROJECTS

The user must be able to create multiple purchasing projects.

Examples:

- Football Turf Production Factory.
- Industrial Machinery Purchase.
- Agricultural Equipment Purchase.
- Manufacturing Equipment Investment.

Each project is independent.

A project must support:

- Project name.
- Project description.
- Project reference number.
- Creation date.
- Optional deadline.
- Project status.
- Multiple production lines.
- Related suppliers.
- Related questionnaires.
- Quotations.
- Comparison results.
- Documents.
- Photos.
- Videos.
- Final decisions.

Project statuses:

- Draft.
- In Preparation.
- Supplier Evaluation.
- Comparison.
- Decision Pending.
- Completed.
- Archived.

A project can be edited, reopened or archived.

Do not create a fixed number of projects or production lines.

The user must be able to add as many as necessary.

---

# 3. PRODUCTION LINE MANAGEMENT

Every purchasing project may contain multiple production lines.

Example:

Project: Football Turf Factory.

Production Line 1: Yarn Production Line.

Production Line 2: Tufting Production Line.

Production Line 3: Coating and Finishing Line.

These are illustrative names.

Users create and manage their own production lines.

Every production line must have:

- Name.
- Description.
- Technical requirements.
- Optional target production capacity.
- Optional budget.
- Optional currency.
- Selected question categories.
- Selected questions.
- Supplier candidates.
- Quotations.
- Evaluation criteria.
- Comparison results.
- Final selected supplier.

Each production line is evaluated independently.

A user must be able to add, edit, archive and delete a line safely.

Deleting a production line must not silently destroy historical purchasing records or central documents.

---

# 4. SUPPLIER MANAGEMENT

Create a central Supplier Registry.

Store reusable supplier profiles.

Each supplier may contain:

- Company name.
- Chinese company name.
- English company name.
- Address.
- Chinese address.
- English address.
- Country.
- City.
- Website.
- Email.
- Phone.
- Contact person.
- Contact person's position.
- Notes.
- Photos.
- Videos.
- Documents.
- Location relationship where available.

A supplier can be reused in different purchasing projects.

However, the following rule is mandatory:

## ONE SUPPLIER PER PRODUCTION LINE RULE

The user previously selected separate suppliers for different production lines.

Therefore:

- A supplier can participate in only one production line within the same purchasing project.
- The same supplier cannot compete in Production Line 1 and Production Line 2 of the same project.
- The same supplier can be reused in a different purchasing project.
- A supplier identity must be stored centrally to avoid duplicate supplier profiles.

If a user tries to assign the same supplier to another production line within the same project, display a clear validation message.

Do not silently duplicate the supplier.

## Supplier participation

Every production line must have its own independent supplier candidate list.

For example:

Line 1:
- Supplier A.
- Supplier B.
- Supplier C.
- Supplier D.

Line 2:
- Supplier E.
- Supplier F.
- Supplier G.

Line 3:
- Supplier H.
- Supplier I.
- Supplier J.

The number of suppliers must not be restricted to 5 or 10.

Users can add or remove candidates at any time, provided the project is not locked.

---

# 5. QUESTION CATEGORY INTEGRATION

This is a critical requirement.

The existing China Travel application already has a Question Library and user-created question categories.

Reuse this existing system.

DO NOT create a second question category system.

DO NOT generate automatic questions from production line names or supplier categories.

The company must choose all questions manually.

## 5.1 Building a production line questionnaire

When opening a production line, provide:

Create Questionnaire.

The user should be able to:

1. Browse existing Question Library categories.
2. Select one or more categories.
3. Select individual questions.
4. Combine questions from different categories into one questionnaire.
5. Rearrange question order.
6. Add a new question if necessary.
7. Review the complete questionnaire.
8. Save it as a production-line questionnaire.

Example:

Production Line 1:

Selected categories:
- Production.
- Quality Control.
- Pricing.
- Shipping.
- Warranty.

The selected questions are combined into one questionnaire.

The user controls which categories and which individual questions are included.

Do not force all questions from every category into every production line.

## 5.2 Questionnaire snapshots

When a questionnaire is assigned to a production line, create a stable questionnaire version.

The questionnaire must preserve:

- Question IDs.
- Original wording.
- Answer types.
- Available choices.
- Question order.
- Required status.
- Units where applicable.

Changes to the central question library must not modify an existing questionnaire version.

Changes to a questionnaire must create a new version rather than silently rewriting previously issued supplier questionnaires.

## 5.3 Common supplier questionnaire

All suppliers competing for the same production line must receive the same common questionnaire version.

This ensures fair and comparable answers.

A supplier-specific supplementary question may be added separately, but it must be clearly marked as an additional question and must not silently alter the shared questionnaire used for standard comparison.

---

# 6. SUPPLIER QUESTIONNAIRE DISTRIBUTION

For each production line, generate supplier-specific questionnaire documents.

The questionnaire can be exported separately for every supplier.

Example:

Production Line 1:

- Supplier A Questionnaire.docx.
- Supplier B Questionnaire.docx.
- Supplier C Questionnaire.docx.

Each document must include:

- Company logo and name.
- Purchasing project name.
- Production line name.
- Supplier name.
- Questionnaire reference number.
- Questionnaire version.
- Issue date.
- Questions.
- Answer fields.
- Optional comments.
- Optional company contact details.

The exported Word files must be professional and ready to send to suppliers.

Support the existing user-defined question answer types.

Question types include:

- Yes / No.
- Short Text.
- Long Text.
- Numeric.
- Single Choice.
- Multiple Choice.
- Date.

For numeric questions, show the requested unit.

Use a consistent document structure.

---

# 7. WORD ANSWER IMPORT — AUTOMATIC PARSING WITH REVIEW

This is a major requirement.

The user may send the generated Word questionnaire to a supplier.

The supplier fills in the answers and returns the DOCX file.

The application must allow the returned Word document to be imported.

## 7.1 Import workflow

1. Select a production line.
2. Select the relevant supplier.
3. Select Import Completed Questionnaire.
4. Choose the returned DOCX file.
5. Parse the document.
6. Match questions using stable question IDs.
7. Extract supplier answers.
8. Display an import review screen.
9. Let the user correct uncertain mappings.
10. Confirm the import.
11. Save the approved answers to the correct supplier and production line.

## 7.2 Machine-readable Word template

When generating Word questionnaires, use a robust document structure.

Each question should have:

- Visible question number.
- Visible question text.
- Unique question reference ID.
- Clearly identifiable answer field.

Where technically feasible, use DOCX content controls, structured metadata or other reliable markers.

Do not depend only on text order.

The supplier may edit formatting or change wording.

The application should still match answers to questions using stable identifiers whenever possible.

## 7.3 Import review screen

Never save imported answers silently.

Before confirmation, show:

- Successfully matched questions.
- Missing answers.
- Unrecognized answers.
- Ambiguous mappings.
- Previously existing answers that would be replaced.
- New attachments, if any.

Provide manual correction for uncertain mappings.

The user must explicitly confirm before imported answers become part of the supplier record.

If an imported answer conflicts with an existing manually recorded answer, preserve the existing answer until the user confirms which value to use.

Store the original returned DOCX in the existing Digital Document Library and link it to the corresponding supplier submission.

## 7.4 Import failure

If a Word file:

- Has missing question identifiers.
- Has deleted question fields.
- Contains unsupported tables.
- Has invalid formatting.
- Contains ambiguous answers.

Do not crash.

Display the affected questions and allow manual mapping or manual answer entry.

Never invent missing answers.

---

# 8. MANUAL ANSWER COLLECTION

Word import is not the only way to collect answers.

The user must also be able to record answers manually.

For example, during a factory visit or supplier meeting:

- Open the supplier.
- Open the production line.
- Open its questionnaire.
- Enter the answers.
- Add notes.
- Attach photos.
- Attach videos.
- Attach documents.

Use the existing China Travel question-answer system where possible.

A supplier answer must always be linked to:

- Purchasing project.
- Production line.
- Supplier.
- Questionnaire version.
- Specific question.

This relationship must be explicit and reliable.

The same question can have different answers from different suppliers.

Answers from Supplier A must never appear under Supplier B.

---

# 9. SUPPLIER QUOTATIONS

In addition to questionnaire answers, create a separate Supplier Quotation section.

A supplier may submit a formal quotation containing commercial terms.

Support:

- Quotation number.
- Quotation date.
- Valid until date.
- Total price.
- Currency.
- Optional line-item costs.
- Equipment price.
- Shipping cost.
- Installation cost.
- Commissioning cost.
- Training cost.
- Optional taxes and other charges.
- Payment terms.
- Delivery period.
- Warranty period.
- Offer notes.
- Original quotation document.

All monetary fields must preserve their currency.

Do not automatically compare amounts from different currencies as if they were equivalent.

Allow the user to configure a project comparison currency and enter exchange rates manually when normalization is needed.

Do not require an internet connection for exchange rate calculations.

The original quotation must always remain accessible.

---

# 10. VIDEOS, PHOTOS AND OTHER MEDIA

Video attachments are mandatory.

Allow videos to be added to:

- Purchasing projects.
- Production lines.
- Supplier profiles.
- Supplier quotations.
- Questionnaire answers.
- Visit records.

Allow:

- Record video with camera.
- Import video from gallery.
- Preview video.
- Play video inside the application.
- Add description.
- Delete attachment.
- See file size and duration.

Support common Android video formats, with MP4 as the primary target.

Use the existing media storage architecture when possible.

Avoid duplicate physical files.

Large videos must not freeze the application.

Provide storage usage information.

Use optional video compression when necessary, without automatically destroying the original recording.

Photos and videos must work offline.

---

# 11. SUPPLIER COMPARISON DASHBOARD

This will be one of the most important screens in the system.

Create a professional comparison dashboard for every production line.

All candidate suppliers must be compared using the same questionnaire version.

Example:

Production Line 1:

| Criteria | Supplier A | Supplier B | Supplier C |
|---|---|---|---|
| Price | Response A | Response B | Response C |
| Capacity | Response A | Response B | Response C |
| Production time | Response A | Response B | Response C |
| Warranty | Response A | Response B | Response C |

The data above is illustrative.

The actual comparison must be built dynamically from the questionnaire and quotation information.

## 11.1 Comparison rules

- Show identical questions side by side.
- Preserve answer types and units.
- Show missing answers as Missing.
- Never interpret missing answers as zero or No.
- Display additional notes.
- Show attachment indicators.
- Allow the user to open original documents, photographs and videos.
- Distinguish questionnaire answers from commercial quotation fields.
- Allow filtering and sorting where meaningful.

For numeric values with matching units, support numeric comparison.

For prices, normalize only when currencies and comparison bases are compatible.

For long text, display expandable answer cells.

For Yes / No, use clear visual indicators.

## 11.2 Different questionnaire versions

If suppliers were issued different questionnaire versions, do not pretend that all their answers are directly comparable.

Identify:

- Common questions.
- Questions unique to certain suppliers.
- Questions missing from older versions.

Allow the user to select equivalent questions for a manual comparison when necessary.

Do not silently merge unrelated questions.

---

# 12. SUPPLIER SCORING AND WEIGHTED EVALUATION

Implement a flexible evaluation system.

The user must be able to configure evaluation criteria independently for each production line.

Example:

- Price: 30%.
- Quality: 25%.
- Production capacity: 20%.
- Delivery time: 15%.
- Warranty and support: 10%.

These values are illustrative only.

The user controls all weights.

Validation:

- All weights must be non-negative.
- Total configured weight must equal 100% before a final weighted ranking is calculated.
- An incomplete evaluation must be clearly identified.

Support a configurable scoring scale, such as 1–5 or 1–10.

Different types of criteria may need different evaluation directions:

- Lower price is generally preferable.
- Shorter delivery time may be preferable.
- Higher production capacity may be preferable.

However, do not automatically convert every free-text answer into a numerical score.

Allow manual scoring with an explanation.

Missing information must not automatically receive zero.

Display an incomplete evaluation warning.

The user makes the final decision.

---

# 13. ONE WINNER PER PRODUCTION LINE

This decision is mandatory.

Only ONE supplier can be selected as the final winner of a production line.

Example:

Production Line 1:
Selected Supplier A.

Production Line 2:
Selected Supplier F.

Production Line 3:
Selected Supplier H.

The selected supplier must be explicitly confirmed by the user.

Before confirming, show:

- Selected supplier.
- Evaluation score.
- Quotation price.
- Important strengths.
- Important weaknesses.
- Other competing suppliers.
- Decision explanation.

Store:

- Selected supplier ID.
- Production line ID.
- Selection date.
- Decision notes.
- Selected questionnaire version.
- Final evaluation result.

All unsuccessful suppliers must remain in the project history.

Never delete rejected suppliers or their quotations.

One production line cannot have two selected winners.

The user may reopen a completed decision with an explicit confirmation and audit record, rather than silently replacing the old result.

---

# 14. REPORT EXPORT SYSTEM

Implement three export formats.

## 14.1 WORD — Supplier Questionnaires and Detailed Reports

Generate:

A. One questionnaire template per production line.

B. One supplier-specific questionnaire per candidate supplier.

C. Detailed supplier answer reports.

D. Individual quotation reports.

E. Final procurement decision documents.

Include:

- Company branding.
- Project details.
- Production line.
- Supplier.
- Questionnaire version.
- Questions and answers.
- Notes.
- Supporting document references.
- Decision information where appropriate.

The generated Word files must be professionally formatted.

## 14.2 EXCEL — Supplier Comparison Matrix

Generate Excel reports containing:

- Suppliers.
- Questionnaires.
- All comparable question answers.
- Price comparisons.
- Numeric specifications.
- Delivery periods.
- Warranty details.
- Weighted scores.
- Final rankings.
- Missing information.

Use one worksheet per production line where appropriate.

Include a project overview worksheet.

Preserve numeric values as numbers, not formatted text, when possible.

## 14.3 POWERPOINT — Management Presentation

Generate a professional PowerPoint presentation.

The presentation should be suitable for management meetings.

Recommended slide structure:

1. Company cover page.
2. Purchasing project overview.
3. Production line overview.
4. Supplier candidates.
5. Technical comparison.
6. Price comparison.
7. Production capacity comparison.
8. Delivery and warranty comparison.
9. Scoring methodology.
10. Supplier rankings.
11. Selected supplier for each production line.
12. Final decision and recommendations.

Use actual project information.

Do not invent values, scores or company information.

The presentation must allow a project-wide overview and individual production-line reports.

Store all generated documents in the existing Digital Document Library.

---

# 15. QR CODE — COMPLETE CHINA TRAVEL DEVICE CLONING

This is a mandatory feature.

The user wants two Android phones running compatible versions of China Travel to contain identical application data after transfer.

This is not ordinary document sharing.

It is a one-way, full application data replacement operation.

## 15.1 Main objective

Phone A is the Sender.

Phone B is the Receiver.

After successful transfer, Phone B must contain the same application-owned user data as Phone A.

The receiver must also remove its old user records and files that do not exist on the sender.

This is an exact clone of transferable application data, not a merge.

## 15.2 Data that must be transferred

Transfer ALL user-owned data from China Travel:

### Travel data

- Locations.
- Location categories.
- Location coordinates.
- Photos.
- Notes.
- Visit records.
- Route-related user data.
- Travel settings.
- Airport selections.

### Question system

- Question categories.
- Question templates.
- Questions.
- Question groups.
- Tags.
- Location-question relationships.
- Answers.
- Historical visits.
- Question attachments.

### Digital Document Library

- PDF.
- DOCX.
- XLSX.
- PPTX.
- Document categories.
- Descriptions.
- Tags.
- Favorites.
- Location relationships.
- Question relationships.
- Reading history, where supported.

### Media

- Photos.
- Videos.
- Video thumbnails.
- Document previews.
- Related metadata.

### Procurement system

- All projects.
- Production lines.
- Supplier profiles.
- Supplier assignments.
- Questionnaires.
- Questionnaire versions.
- Supplier responses.
- Imported Word files.
- Quotations.
- Comparison results.
- Scores.
- Selected suppliers.
- Decision notes.
- Reports.
- Related photos and videos.

All physical files must be transferred, not just their database references.

## 15.3 Device-specific exclusions

Do not blindly copy device-level permissions, operating-system settings, active Bluetooth sessions, temporary caches or application update files.

Do not transfer private signing keys or unprotected authentication secrets.

User-owned app settings should be transferred where appropriate.

Secrets such as API credentials require separate secure handling and must never be exposed in QR codes or logs.

The goal is an identical user-data state, not an unsafe copy of device-specific security information.

## 15.4 QR connection workflow

Sender:

1. Open Settings.
2. Select Full Device Transfer.
3. Select Send All Data.
4. Generate a temporary QR code.

Receiver:

1. Open Settings.
2. Select Full Device Transfer.
3. Select Receive Data.
4. Scan the sender QR code.

After scanning:

- Establish a local device connection.
- Authenticate both devices.
- Check application version.
- Check data schema compatibility.
- Calculate transfer size.
- Check receiver storage capacity.
- Show a preview of all data to be replaced.
- Require explicit receiver confirmation.

QR codes must contain only temporary session and connection information, not the actual files or full database.

## 15.5 Offline transfer

The transfer must work without cloud storage or a remote backend.

Prefer:

- Android Nearby Connections when supported.
- Wi-Fi Direct where appropriate.
- Secure local network transfer when both devices are on the same network.

Hide transport details behind a dedicated transfer service.

Evaluate package compatibility with the project's Flutter and Android versions before implementation.

Provide a fallback transport when a device does not support the preferred method.

## 15.6 Progress screens

Both phones must show the transfer state.

Sender screen:

- Connecting.
- Preparing data.
- Sending.
- Verifying.
- Completed.

Receiver screen:

- Waiting for sender.
- Receiving.
- Importing.
- Verifying.
- Replacing existing data.
- Completed.

Show:

- Total files.
- Total data size.
- Transferred data.
- Transfer percentage.
- Current transfer status.
- Errors if any.

Large video and document files must use chunked transfer.

Support transfer resumption where technically practical.

## 15.7 Exact replacement and safe deletion

This is critical.

Do not delete receiver data when the QR code is scanned.

Correct workflow:

1. Create a complete sender snapshot.
2. Calculate file sizes and integrity hashes.
3. Transfer files into temporary receiver storage.
4. Validate all received files.
5. Validate database records and relationships.
6. Prepare the complete replacement dataset.
7. Back up the current receiver data temporarily.
8. Replace the receiver's transferable application data.
9. Verify the new data.
10. Commit the new dataset.
11. Delete obsolete receiver files that are not referenced by the sender snapshot.
12. Confirm success to both devices.

If any critical operation fails:

- Preserve or restore the original receiver data.
- Do not report success.
- Provide an understandable error.
- Allow the user to retry.

Use checksums such as SHA-256 for file-integrity verification.

Use atomic or transactional replacement where practical.

## 15.8 Version compatibility

The sender and receiver should run the same compatible China Travel release.

Check:

- Application version.
- Data schema version.
- Required migration support.

If incompatible:

- Do not replace receiver data.
- Explain which version must be updated.
- Allow retry after both devices become compatible.

Do not silently downgrade application data.

## 15.9 Transfer completion

The receiving device must send a verified completion acknowledgement.

Only then should the sending device show:

Transfer Completed.

Both devices must show a successful completion screen.

The transfer session must expire and its temporary QR credentials must become invalid after completion.

Document in the interface that this is one-way replacement, not continuous two-way synchronization.

After transfer, future edits on either phone do not automatically appear on the other phone.

A new full transfer is required.

---

# 16. DATA MODEL AND LOCAL STORAGE

Reuse the existing local JSON architecture if it can safely support the required relationships and media storage.

Do not introduce a remote server.

Do not create duplicate question categories.

Do not create duplicate document storage.

Recommended logical entities:

- CompanyProfile.
- ProcurementProject.
- ProductionLine.
- Supplier.
- LineSupplierAssignment.
- LineQuestionnaire.
- QuestionnaireVersion.
- QuestionnaireQuestionSnapshot.
- SupplierSubmission.
- SupplierAnswer.
- SupplierQuotation.
- EvaluationCriterion.
- SupplierEvaluation.
- ProcurementDecision.
- ProcurementMedia.
- DeviceTransferSession.

Use stable IDs.

Separate reusable supplier profiles from project-specific supplier assignments.

The same supplier can be reused across projects but must not participate in multiple lines of the same project.

Each supplier submission must reference a specific questionnaire version.

All historical quotations, answers and decisions must remain traceable.

Do not overwrite previously issued questionnaire records.

Implement safe migration and backups.

---

# 17. UI/UX DESIGN

Maintain the existing China Travel design language:

- Minimal white theme.
- Blue primary color.
- Clean modern cards.
- Professional typography.
- Lucide-style icons.
- Smooth but restrained animations.
- Responsive Android design.

Interface languages:

- Turkmen.
- Russian.

Supplier-entered content may be in any language.

Recommended navigation structure:

Procurement:
- Projects.
- Suppliers.
- Comparisons.
- Reports.

Project details:
- Overview.
- Production Lines.
- Suppliers.
- Documents.
- Reports.

Production line details:
- Overview.
- Questionnaire.
- Suppliers.
- Responses.
- Quotations.
- Comparison.
- Evaluation.
- Decision.

Do not overcrowd screens.

Use clear breadcrumbs and project/line context so that users always know which procurement project they are working in.

---

# 18. TESTING AND ACCEPTANCE CRITERIA

### Project and supplier management

- [ ] Multiple projects can be created.
- [ ] Projects contain multiple production lines.
- [ ] Each line supports an independent supplier list.
- [ ] The same supplier cannot enter two lines of the same project.
- [ ] The same supplier can be reused in another project.
- [ ] Supplier information is not duplicated unnecessarily.

### Questionnaires

- [ ] Existing question categories are reused.
- [ ] No automatic questions are generated.
- [ ] Multiple categories can be combined.
- [ ] Questions can be selected individually.
- [ ] All suppliers in one line receive the same questionnaire version.
- [ ] Future question changes do not rewrite issued questionnaires.

### Word importing

- [ ] DOCX questionnaires can be generated.
- [ ] Supplier-specific questionnaire files can be generated.
- [ ] Completed DOCX files can be imported.
- [ ] Answers are matched using stable IDs.
- [ ] Import review works.
- [ ] Ambiguous mappings can be corrected.
- [ ] Existing answers are not silently overwritten.
- [ ] Original returned documents are preserved.

### Evaluation

- [ ] Supplier answers can be compared.
- [ ] Missing answers are clearly identified.
- [ ] Numeric values can be compared correctly.
- [ ] Different currencies are not silently treated as equivalent.
- [ ] Evaluation weights work.
- [ ] Incomplete evaluations are identified.
- [ ] Exactly one winning supplier can be confirmed per line.
- [ ] Historical rejected offers remain available.

### Media and reports

- [ ] Photos can be added.
- [ ] Videos can be added and played offline.
- [ ] Documents can be attached.
- [ ] Word export works.
- [ ] Word import works.
- [ ] Excel comparison export works.
- [ ] PowerPoint presentation export works.
- [ ] Reports are stored in the central Document Library.

### QR transfer

- [ ] Sender generates a temporary QR code.
- [ ] Receiver scans and authenticates.
- [ ] Devices connect without internet.
- [ ] Application compatibility is checked.
- [ ] Transfer size is calculated.
- [ ] Receiver storage is checked.
- [ ] All user-owned records are transferred.
- [ ] All actual photo and video files are transferred.
- [ ] All actual document files are transferred.
- [ ] Hash verification works.
- [ ] Receiver data is replaced only after verification.
- [ ] Obsolete receiver records and files are removed after commit.
- [ ] Failed transfer does not destroy existing data.
- [ ] Both phones show success only after confirmation.

### Existing functionality

- [ ] Travel map remains functional.
- [ ] Locations remain intact.
- [ ] Question Library remains functional.
- [ ] Digital Document Library remains functional.
- [ ] Existing photographs and files remain intact.
- [ ] Existing routes remain functional.
- [ ] Turkmen and Russian interfaces work.
- [ ] APK builds successfully.

---

# 19. IMPLEMENTATION ORDER

Develop this module incrementally.

PHASE 1 — Existing project analysis and architecture.

PHASE 2 — Company workspace and procurement projects.

PHASE 3 — Production line and supplier management.

PHASE 4 — Existing question category integration and questionnaire versioning.

PHASE 5 — Supplier-specific Word questionnaire generation.

PHASE 6 — DOCX response parsing and review workflow.

PHASE 7 — Quotations and supplier response collection.

PHASE 8 — Comparison dashboard and weighted evaluation.

PHASE 9 — Single winning supplier decision per production line.

PHASE 10 — Photo and video integration.

PHASE 11 — Word, Excel and PowerPoint reporting.

PHASE 12 — Full QR device cloning and safe replacement.

PHASE 13 — Regression testing and final APK build.

After every phase, report changed files, dependencies, tests and remaining issues.

Do not implement all phases in one uncontrolled change.

---

# FINAL DEVELOPMENT DIRECTIVE

The main purpose of this system is to help one company compare multiple suppliers objectively before purchasing industrial production lines.

The company must be able to manage multiple purchasing projects, multiple production lines and independent suppliers.

For every production line, all competing suppliers must receive the same standardized questionnaire.

The company must be able to collect responses manually or import completed Word questionnaires.

It must compare technical answers, prices, quotations, quality, capacity, delivery times and warranties.

It must support weighted evaluation but leave the final supplier selection to the user.

Exactly one supplier must be selected for each production line.

All information must remain locally stored, with complete offline capability.

The QR transfer system must allow two compatible Android phones to exchange a complete, verified copy of all user-owned China Travel application data, including procurement records, questions, answers, documents, photographs and videos.

Prioritize accuracy, data integrity, secure transfer, clear user experience and maintainable Flutter architecture.

Inspect the existing project before implementation.

Preserve all existing data.

Do not unnecessarily rebuild working modules.

Deliver a fully integrated, tested feature inside China Travel.

---

# Kullanıcının son mühendislik notu

Son bir mühendislik notum
Bu sistemde iki konuyu özellikle korumanı istiyorum:

Birincisi: Her hattın firmalarına aynı soru formunun aynı sürümü gitmeli. Aksi takdirde teklifleri adil biçimde karşılaştırmak zorlaşır.

İkincisi: QR aktarımında eski telefon verileri doğrulama tamamlanmadan silinmemeli. Video ve belge dosyaları yüzlerce megabayt olabilir. Aktarım kesilirse hiçbir bilgi kaybolmamalı.

Böylece satın alma modülü yalnızca firma listesi tutan bir ekran değil, şirketin karar sürecini baştan sona kayıt altına alan bir sistem olacak.
