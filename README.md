# FinSaarthi - AI-Powered Banking Service Assistant

**Project:** hackathonAwtMumbai  
**Type:** Salesforce DX Project (API v66.0)  
**Purpose:** An intelligent, multilingual banking assistant for Financial Services Cloud providing secure customer interactions with OTP authentication, account inquiries, transaction history, and dispute resolution.

---

## Table of Contents
1. [Project Overview](#project-overview)
2. [AI Components & Bot Architecture](#ai-components--bot-architecture)
3. [Flows (18 Total)](#flows-18-total)
4. [Custom Objects & Data Models](#custom-objects--data-models)
5. [Apex Classes](#apex-classes)
6. [Quick Actions](#quick-actions)
7. [Architecture & Data Flow](#architecture--data-flow)
8. [Integration Points](#integration-points)
9. [Setup & Deployment](#setup--deployment)

---

## Project Overview

### Key Features
- ✅ **Multilingual Support:** English and Hindi conversations
- ✅ **Secure Authentication:** OTP-based verification for accessing financial data
- ✅ **Omnichannel:** Supports Embedded Messaging, WhatsApp, Facebook, Line, SMS, and more
- ✅ **Intelligent Routing:** Context-aware topic selection with automatic escalation
- ✅ **Document AI Integration:** Automated document extraction for disputes and cases
- ✅ **Financial Operations:** Account balance queries, transaction history, dispute management, and EMI calculations

### Technology Stack
- **Language:** Apex, Lightning Flow, Agent DSL (Domain-Specific Language)
- **API Version:** 66.0
- **Testing:** Jest unit tests for LWC components
- **Code Quality:** ESLint, Prettier

---

## AI Components & Bot Architecture

### Einstein Service Agent: FinSaarthi
- **Location:** `force-app/main/default/bots/FinSaarthi/`
- **Configuration File:** `FinSaarthi.bot-meta.xml`
- **Type:** Agentforce Service Agent with advanced DSL capabilities

**Core Capabilities:**
- Intelligent conversation routing based on customer intent
- Multi-turn conversations with context preservation
- Automatic escalation to human agents
- Language-aware responses (EN/Hindi)

### Agent Logic Architecture
**File:** `force-app/main/default/aiAuthoringBundles/FinSaarthi_22/FinSaarthi_22.agent`

#### Entry Point: Topic Selector
Routes customer requests to appropriate handling flows:
- Service Customer Verification (OTP)
- Financial Account Balance Inquiry
- Financial Account Transaction Details
- Credit Card Dispute Resolution
- General FAQs & Information

#### Core Topics & Workflows

**1. Service Customer Verification**
- Validates customer identity using OTP
- Sends verification code via email
- Sets `isVerified` flag for downstream flows
- Max 3 attempts with automatic escalation

**2. FinclAcctBalancesRequest**
- Fetches account balances (Savings, Credit Cards, Loans)
- Requires prior OTP verification
- Returns formatted balance information with last update timestamp

**3. Financial_Account_Transaction_Details**
- Retrieves transaction history with filters (date range, amount, type)
- Displays last 10-30 transactions
- Shows dispute eligibility per transaction

**4. Frictionless_Credit_Card_Dispute**
- Identifies disputed transactions
- Initiates dispute workflow
- Attaches supporting documents
- Routes to human team for review

**5. GeneralFAQ**
- Answers common banking questions
- Provides self-service information
- Routes to specialized topics when needed

#### Key Variables Tracked

| Variable | Type | Purpose |
|----------|------|---------|
| `isVerified` | Boolean | Authentication gate for sensitive data |
| `requestedTask` | String | User intent (balance/transactions/dispute) |
| `transactionAccountId` | String | Selected account context |
| `contactId` | String | Customer identifier |
| `disputeMarked` | Boolean | Dispute workflow state |
| `otpAttempts` | Integer | Security attempt tracking |
| `preferredLanguage` | String | EN or Hindi |
| `escalationReason` | String | Reason for human handoff |

### Conversation Message Definitions
- **FinSaarthi_InitialMessage:** Initial greeting with service options
  - Check Account Balance
  - View Transactions
  - Report Dispute
  - General Questions

- **FinSaarthi_AutoStarting:** Auto-start message configuration for persistent conversations

### AI Evaluation & Testing
- **File:** `force-app/main/default/aiEvaluationDefinitions/FinSaarthi_Test.aiEvaluationDefinition-meta.xml`
- Tests agent responses for accuracy, relevance, and security compliance
- Validation rules ensure no unverified data exposure

---

## Flows (18 Total)

### Group 1: Authentication & Verification

#### 1. **Customer_OTP_Verification**
- **Trigger:** Customer requests OTP in agent
- **Process:**
  - Generates 5-digit OTP code
  - Sends via `OTP_Verification_Email_HTML` template
  - Compares user input against stored OTP__c field on Contact
  - Sets verification flag if successful
- **Error Handling:** Invalid OTP, expired codes, max attempts exceeded
- **Variables:** `isVerified`, `otpAttempts`, `contactId`

#### 2. **Customer_Verification**
- **Purpose:** Initial identity confirmation
- **Process:** Cross-references contact records with provided information
- **Returns:** Contact ID for downstream flows

---

### Group 2: Financial Account & Balance Data

#### 3. **Retrieve_FinancialAccountBalance**
- **API:** Queries `FinancialAccountBalance` object
- **Inputs:** `contactId`, optional account filter
- **Outputs:** Balance amount, currency, last update timestamp
- **Error Handling:** Account not found, null balance checks
- **Performance:** Indexed queries on Contact__c field

#### 4. **Retrieve_FinancialAccount_Records**
- **Purpose:** Fetch all financial accounts linked to customer
- **Query:** `FinancialAccount` records where `OriginatingAccount__c = Contact`
- **Outputs:** List of accounts with type (Loan, Savings, Credit Card), account number, status
- **Return Status:** SUCCESS (found records) or ERROR (no accounts)

#### 5. **Retrieve_FinancialAccountTransactions**
- **API:** Queries `FinancialAccountTransaction` records
- **Filters:** Date range (last 30/90 days), amount thresholds, transaction type
- **Outputs:** Transaction ID, date, amount, merchant, category, dispute status
- **Limit:** Returns last 50 transactions (paginated)
- **Performance:** Indexed queries on Account__c and Date__c

#### 6. **Agent_FetchLoanData**
- **Trigger:** Auto-launched flow for loan inquiries
- **Filter:** `FinancialAccount.Type = 'Loan'`
- **Outputs:** Loan accounts with principal balance, interest rate, EMI amount, tenure
- **Special Features:** Calls `emiCalculator` for restructuring options

#### 7. **Fetch_Issued_Cards**
- **Purpose:** Get active credit/debit cards
- **Query:** `IssuedCard` where Contact = `contactId` AND Status = 'Active'
- **Outputs:** Card last 4 digits, type, issuer, activation date, expiry date

---

### Group 3: Dispute & Transaction Management

#### 8. **Fetch_Disputed_Credit_Card_Transactions**
- **API:** Queries `FinancialAccountTransaction` with dispute flags
- **Query:** `Status = 'Dispute' AND Contact = {contactId}`
- **Outputs:** All disputed transactions with claim status, filed date
- **Error Handling:** Database errors, no disputed records
- **Returns:** Error/Success status

#### 9. **Mark_Transaction_as_Dispute**
- **Purpose:** Initiate dispute process
- **Update:** Set `FinancialAccountTransaction.Status = 'Dispute'`
- **Additional:** Creates linked `Document_Details__c` record for evidence
- **Trigger:** User confirmation in agent
- **Apex Handler:** `updateFATRecord.cls`

#### 10. **Provide_Provisional_Credit_for_FAT_record**
- **Purpose:** Allocate provisional credit for disputed amount
- **Process:**
  - Validates claim eligibility (dispute age < 90 days)
  - Creates credit entry in financial account
  - Updates claim status to "Provisional Credit Approved"
  - Sends customer notification email
- **Conditions:** Disputes must be < $5000 or have supporting documents

---

### Group 4: Document Processing & AI Extraction

#### 11. **Extract_Document_Data_QuickAction**
- **Type:** Quick Action flow on Document_Details__c
- **Process:**
  - Retrieves uploaded document (ContentDocument)
  - Calls Document AI API via `DocumentAI_Callout.cls`
  - Extracts structured data (invoice schema)
  - Stores results in `Document_Details__c.Extracted_DocDetails__c`
- **Supported:** PDFs, JPGs, PNGs
- **Extracted Fields:** Invoice number, date, amount, vendor, line items

#### 12. **Fetch_Document_Details**
- **Purpose:** Retrieve stored document metadata
- **Query:** `Document_Details__c` where `Case__c = caseId`
- **Outputs:** Extracted data, upload date, content version ID

#### 13. **Update_Case_with_Doc_Details**
- **Purpose:** Link extracted document data to support case
- **Process:**
  - Gets extracted document data
  - Updates Case description/comments with extracted info
  - Attaches document link to case record
  - Notifies assigned agent

---

### Group 5: Case & Routing

#### 14. **Create_Case_Enhanced_Custom**
- **Trigger:** Dispute initiated or human escalation
- **Inputs:** Customer context, issue type, dispute amount, related documents
- **Process:**
  - Creates Case record with all details
  - Links to Document_Details__c records
  - Sets priority (High for disputes > $1000)
  - Assigns to appropriate queue
- **Outputs:** Case number, assignment details

#### 15. **Flow_Agent_to_Human**
- **Purpose:** Route MessagingSession to human agents
- **Queue Routing:** Uses `QueueRoutingConfig` to find available agents
- **Process:**
  - Finds appropriate queue based on skill/language
  - Routes conversation session
  - Notifies agent in Service Console
  - Transfers conversation context
- **Escalation Reason Preserved:** For agent reference

#### 16. **Flow_ServiceAgent_Route_To_Work**
- **Purpose:** Internal service agent work routing
- **Manages:** Agent capacity, skill-based routing, load balancing

---

### Group 6: Agent Support Services

#### 17. **agent_getContentVersion**
- **Purpose:** Retrieve document versions for processing
- **Query:** Fetches ContentVersion records linked to ContentDocument
- **Use Case:** Getting latest document version for AI extraction

#### 18. **agent_schedule_call**
- **Purpose:** Schedule customer callback or outbound call
- **Creates:** Task record with scheduled time
- **Notifications:** Sends SMS/email confirmation to customer
- **Integration:** With Service Cloud Voice

---

## Custom Objects & Data Models

### Document_Details__c (Custom Object)
**Purpose:** Stores AI-extracted document information for disputes and cases

**Field Schema:**
| Field | Type | Required | Purpose |
|-------|------|----------|---------|
| `Name` | Text | ✓ | Document identifier (auto-generated) |
| `Case__c` | Lookup(Case) | | Links document to support case |
| `ContentDocumentLink_Id__c` | Text | | Reference to uploaded file in CRM |
| `Extracted_DocDetails__c` | Long Text Area | | AI-extracted data (JSON format) |
| `Messaging_Session__c` | Lookup(MessagingSession) | | Links document to conversation context |
| `Document_Type__c` | Picklist | | Invoice, Receipt, Agreement, Bank Statement, etc. |
| `Upload_Date__c` | Date | | Document upload timestamp |
| `Extraction_Status__c` | Picklist | | Pending, Extracted, Error |

**Sample Data Structure:**
```json
{
  "invoice_number": "INV-2024-001",
  "invoice_date": "2024-01-15",
  "vendor": "Merchant Store XYZ",
  "amount": 5000.00,
  "currency": "USD",
  "line_items": [
    {
      "description": "Product A",
      "quantity": 2,
      "unit_price": 2000,
      "total": 4000
    }
  ],
  "payment_method": "Credit Card",
  "transaction_id": "TXN-12345678"
}
```

### Standard Objects Extended

#### Account
- **Enhanced for:** Multi-channel messaging relationships
- **Key Fields:** Account name, type (Business/Individual), status
- **Related Contacts:** Link to banking customers

#### Contact
- **Custom Fields Added:**
  - `OTP_Code__c` - Verification code (text, encrypted)
  - `Preferred_Language__c` - EN or Hindi
  - `Last_Verification_Date__c` - Timestamp
- **Linked to:** Financial accounts via relationship
- **Messaging:** Linked MessagingEndUser for omnichannel

#### Case
- **Enhancements:**
  - Link to `Document_Details__c` (1:N relationship)
  - Dispute metadata fields
  - Service level agreement tracking
  - Document attachment tracking

#### FinancialAccount
- **Schema:**
  - `Name` - Account identifier
  - `Type` - Loan, Savings, CreditCard, MoneyMarket
  - `Status` - Active, Closed, Suspended
  - `OriginatingAccount__c` - Link to Contact
  - `CurrentBalance` - Account balance
  - `CreditLimit` - For credit accounts
  - `InterestRate` - For loan products
  - `Relationship_Active_Date` - When account opened with bank

**Relationships:**
- 1:N with FinancialAccountBalance (balance snapshots)
- 1:N with FinancialAccountTransaction (transaction history)
- 1:N with IssuedCard (credit/debit cards)

#### FinancialAccountBalance
- **Fields:**
  - `FinancialAccount__c` - Parent account
  - `Balance` - Current balance amount
  - `Currency__c` - Currency code (USD, INR, etc.)
  - `ClearedBalance` - Settled amount
  - `PendingTransactions` - Uncleared amount
  - `LastUpdate__c` - When balance was last updated

#### FinancialAccountTransaction (FAT)
- **Fields:**
  - `FinancialAccount__c` - Parent account
  - `TransactionDate` - When transaction occurred
  - `Amount` - Transaction amount
  - `Merchant` - Vendor/merchant name
  - `Category` - Transaction category (grocery, travel, etc.)
  - `Status` - Completed, Pending, Dispute
  - `ReferenceNumber` - Bank reference ID
  - `DisputeEligible` - Boolean flag
  - `DisputedDate__c` - When marked as disputed
- **Dispute Fields:**
  - `DisputeStatus__c` - Not Disputed, Submitted, Under Review, Provisional Credit, Resolved
  - `ClaimAmount__c` - Claimed amount
  - `Description__c` - Customer's dispute reason

#### IssuedCard
- **Fields:**
  - `Contact__c` - Card holder contact
  - `CardNumber_Last4__c` - Last 4 digits (stored encrypted)
  - `CardType` - Credit, Debit, Prepaid
  - `Issuer` - Bank/institution
  - `Status` - Active, Inactive, Expired, Blocked
  - `ExpiryDate` - Card expiration
  - `ActivationDate` - When card was activated
  - `DailyLimit` - Spending limit per day
  - `CardNetwork` - Visa, Mastercard, etc.

#### MessagingSession
- **Purpose:** Tracks customer conversations
- **Fields:**
  - `MessagingChannel` - Embedded, WhatsApp, Facebook, SMS, etc.
  - `Contact__c` - Customer link
  - `Status` - Active, Closed, Archived
  - `StartTime` - Conversation start
  - `EndTime` - Conversation end
  - `MessageCount` - Total messages
  - `Resolution` - Self-service, Escalated, Resolved

#### MessagingEndUser
- **Purpose:** End-user profile for messaging
- **Fields:**
  - `Name` - User identifier
  - `Contact__c` - Link to CRM contact
  - `MessagingPlatformId` - External platform ID
  - `Status` - Active, Inactive, Opted-out

#### UserIdentification__c (Custom Object)
- **Purpose:** Identity verification records
- **Fields:**
  - `Contact__c` - Identified contact
  - `IDType` - Aadhar, PAN, DL, Passport
  - `IDNumber` - Masked ID value
  - `VerifiedDate` - Verification timestamp
  - `VerificationStatus` - Verified, Pending, Rejected

---

## Apex Classes

### 1. DocumentAI_Callout.cls
**Purpose:** Integrates with Salesforce Document AI API for automated document extraction

**Key Methods:**
- `extractDocumentData(ContentVersion contentDoc)` - Main extraction method
- `parseResponse(String response)` - Parses API response
- `storeExtractedData(Document_Details__c docDetail, String data)` - Saves results

**Configuration:**
- Schema: `Invoice_Schema` (predefined extraction model)
- Supports: PDFs, JPGs, PNGs
- Extracts: Invoice number, date, amount, vendor, line items

**Sample Call:**
```apex
DocumentAI_Callout extractor = new DocumentAI_Callout();
Document_Details__c docDetail = [SELECT Id FROM Document_Details__c WHERE Id = :docId];
String extractedData = extractor.extractDocumentData(contentDoc);
```

### 2. OAuthTokenUtil.cls
**Purpose:** Obtains OAuth tokens for Document AI service authentication

**Key Methods:**
- `getToken()` - Retrieves fresh OAuth token
- `validateToken(String token)` - Checks token expiry
- `refreshToken()` - Obtains new token before expiry

**Configuration:**
- Stores credentials in Named Credentials
- Handles token caching
- Auto-refresh before expiry

**Use Case:** Called by DocumentAI_Callout before API invocation

### 3. emiCalculator.cls
**Purpose:** Calculates loan EMI and restructuring options

**Key Methods:**
- `calculateEMI(Decimal principal, Decimal rate, Integer tenure)` - Standard EMI formula
- `getRestructuringOptions(Loan loan)` - Calculates alternative tenures/rates
- `calculateMoratoriumImpact(Loan loan, Integer months)` - EMI with payment pause

**Formula Used:**
```
EMI = P × r × (1 + r)^n / ((1 + r)^n - 1)
Where:
- P = Principal
- r = Monthly interest rate (Annual rate / 12)
- n = Tenure in months
```

**Restructuring Options Provided:**
1. **Tenure Extension:** Add 6/12/24 months, recalculate EMI
2. **Moratorium:** Skip 3/6 months, extend tenure
3. **Rate Reduction:** If eligible for lower rate tier

**Returns:**
```json
{
  "currentEMI": 25000,
  "currentTenure": 60,
  "options": [
    {
      "type": "Tenure Extension",
      "newTenure": 72,
      "newEMI": 22500,
      "totalInterest": 250000
    }
  ]
}
```

### 4. ContactOTPEmailService.cls
**Purpose:** Generates and sends OTP verification codes via email

**Key Methods:**
- `generateOTP()` - Creates 5-digit random code
- `sendOTPEmail(Contact contact, String otp)` - Sends via email template
- `validateOTP(String inputOTP, String storedOTP)` - Compares codes

**Process:**
1. Generates 5-digit OTP code
2. Stores in `Contact.OTP_Code__c`
3. Sets expiry (valid for 10 minutes)
4. Sends via `OTP_Verification_Email_HTML` template
5. Tracks attempt count

**Email Template:**
```
Subject: Your FinSaarthi Security Code
Body: 
Your verification code is: XXXXX
This code is valid for 10 minutes.
Do not share with anyone.
```

**Security Features:**
- Max 3 attempts allowed
- 10-minute expiry
- Attempt throttling (5-min wait between tries)
- Code encrypted at rest

### 5. EmailNotificationService.cls
**Purpose:** Bulkified email service for mass notifications

**Key Methods:**
- `sendNotification(List<String> recipients, String templateName, Map<String, String> context)` - Batch send
- `validateEmailLimits()` - Ensures 5000/day org limit not exceeded
- `trackEmailCampaign()` - Logs sent emails for reporting

**Features:**
- Handles 500+ emails per batch
- Graceful failure handling
- Duplicate prevention
- Template support with dynamic fields

**Use Cases:**
- Dispute status updates
- Account alerts
- Transaction notifications
- Promotional communications

**Error Handling:**
- Logs failed sends
- Retries failed batches
- Reports quota issues

### 6. ContentDocumentLinkTriggerHandler.cls
**Purpose:** Manages automatic document linking and versioning when files are attached

**Key Trigger Logic:**
- Auto-creates Document_Details__c on file upload
- Maintains version history
- Prevents duplicate attachments
- Cleans up orphaned versions

**Events Handled:**
- BEFORE INSERT: Validation
- AFTER INSERT: Document creation
- BEFORE DELETE: Cascade cleanup

### 7. updateFATRecord.cls
**Purpose:** Updates FinancialAccountTransaction records to mark disputes

**Key Methods:**
- `markAsDispute(Set<Id> fatIds, String reason)` - Marks FAT as disputed
- `createDisputeCase(Set<Id> fatIds)` - Creates linked case record
- `sendDisputeNotification(List<FinancialAccountTransaction> records)` - Notifies customer

**Trigger Context:** Invoked by Mark_Transaction_as_Dispute flow

**Process:**
1. Validates dispute eligibility (< 90 days old)
2. Sets Status to 'Dispute'
3. Records dispute date/time
4. Creates Document_Details__c for evidence
5. Creates Case record
6. Sends customer confirmation email

### 8. EmailNotificationServiceTest.cls
**Purpose:** Unit test class for EmailNotificationService

**Test Coverage:**
- Email sending success scenarios
- Limit validation
- Template substitution
- Batch processing
- Error handling
- Duplicate prevention

**Test Methods:**
- `testBulkEmailSend()`
- `testEmailLimitValidation()`
- `testTemplateSubstitution()`
- `testErrorHandling()`

---

## Quick Actions

### Document_Details__c.Extract_Document
- **Type:** Flow-based quick action
- **Location:** Document_Details record
- **Triggers:** `Extract_Document_Data_QuickAction` flow
- **Purpose:** One-click document extraction via Document AI
- **Returns:** Extracted data populated in `Extracted_DocDetails__c` field

---

## Architecture & Data Flow

### High-Level Architecture Diagram
```
┌─────────────────────────────────────────────────────────┐
│           Omnichannel Communication Layer              │
│  (WhatsApp, Facebook, SMS, Embedded, Line, etc.)      │
└──────────────┬──────────────────────────────────────────┘
               │
               ↓
┌─────────────────────────────────────────────────────────┐
│          Einstein Service Agent: FinSaarthi             │
│  - Topic Selection → Verification → Task Routing        │
│  - Multilingual (EN, Hindi)                             │
│  - Context Preservation & Escalation                    │
└──────────┬────────────────────────────────┬──────────────┘
           │                                │
    [Agent Topics]                    [Variable Tracking]
           │                                │
    ├─ Verify Customer                 ├─ isVerified
    ├─ Balance Inquiry                  ├─ requestedTask
    ├─ Transaction History              ├─ contactId
    ├─ Dispute Resolution               ├─ otpAttempts
    └─ FAQs                             └─ escalationReason
           │
           ↓
┌─────────────────────────────────────────────────────────┐
│              Flow Orchestration Layer (18 Flows)        │
├──────────────────────────────────────────────────────────┤
│ Auth Flows  │ Data Flows  │ Dispute Flows │ Case Flows  │
│             │             │               │             │
│ Verify OTP  │ Fetch Accts │ Mark Dispute  │ Create Case │
│ Verify Cust │ Fetch Bal   │ Extract Docs  │ Route Human │
│             │ Fetch Trans │ Prov. Credit  │ Log Activity│
└────────┬────────────────────────────────────────────┬───┘
         │                                            │
         ↓                                            ↓
┌─────────────────────────────────────────────────────────┐
│            Apex Business Logic Layer                    │
├──────────────────────────────────────────────────────────┤
│ • OTP Generation & Validation                           │
│ • EMI Calculations & Restructuring Options              │
│ • Document AI Integration (Extraction)                  │
│ • Email Notifications (Bulkified)                       │
│ • Document Version Management                           │
│ • FAT Record Updates & Dispute Marking                  │
└────────┬──────────────────────────────┬─────────────────┘
         │                              │
         ↓                              ↓
┌──────────────────────┐      ┌──────────────────────────┐
│  Standard Objects    │      │   Custom Objects         │
├──────────────────────┤      ├──────────────────────────┤
│ • Account            │      │ • Document_Details__c    │
│ • Contact            │      │ • UserIdentification__c  │
│ • Case               │      │                          │
│ • FinancialAccount   │      │                          │
│ • FAT (Transactions) │      │                          │
│ • IssuedCard         │      │                          │
│ • MessagingSession   │      │                          │
│ • MessagingEndUser   │      │                          │
└──────────────────────┘      └──────────────────────────┘
         │                              │
         └──────────────┬───────────────┘
                        ↓
         ┌──────────────────────────┐
         │  Salesforce Data Layer   │
         │  (Database + Files)      │
         └──────────────────────────┘
```

### Complete Customer Journey - Dispute Resolution

```
Customer initiates chat
        ↓
[FinSaarthi Agent receives message]
        ↓
Topic Selector routes to Dispute Handler
        ↓
[Customer_Verification Flow]
  → Retrieves Contact record
  → Sets contactId variable
        ↓
[Customer_OTP_Verification Flow]
  → ContactOTPEmailService generates OTP
  → Email sent to customer
  → Customer enters OTP
  → Validated against Contact.OTP_Code__c
  → Sets isVerified = true
        ↓
[Fetch_Issued_Cards Flow]
  → Queries IssuedCard records
  → Displays active cards to customer
        ↓
[Fetch_Disputed_Credit_Card_Transactions Flow]
  → Queries FinancialAccountTransaction records
  → Filters for dispute-eligible transactions
  → Displays to customer for selection
        ↓
Customer selects transaction to dispute
        ↓
[Mark_Transaction_as_Dispute Flow]
  → updateFATRecord.cls marks FAT.Status = 'Dispute'
  → Creates Document_Details__c record
        ↓
[Extract_Document_Data_QuickAction Flow]
  → User uploads bill/invoice
  → DocumentAI_Callout extracts structured data
  → OAuthTokenUtil provides service authentication
  → Extracted data stored in Document_Details__c
        ↓
[Create_Case_Enhanced_Custom Flow]
  → Creates Case record
  → Links to Document_Details__c
  → Links to FinancialAccountTransaction
  → Sets priority (High if > $1000)
        ↓
[Flow_Agent_to_Human Flow]
  → Routes MessagingSession to human agent queue
  → Preserves conversation context
  → Notifies assigned agent in Service Console
        ↓
[Human Agent Reviews]
  → Accesses extracted document data
  → Reviews dispute details
  → Initiates resolution
        ↓
[Provide_Provisional_Credit_for_FAT_record Flow]
  → EmailNotificationService sends approval email
  → FinancialAccountBalance updated
  → Case marked resolved
        ↓
Customer notified of resolution
```

### Data Relationships Diagram
```
Contact
  ├─ OTP_Code__c (verification)
  ├─ Preferred_Language__c
  └─ 1:N → MessagingEndUser
      └─ MessagingSession
          ├─ Messages (history)
          └─ 1:N → Document_Details__c
              ├─ Extracted_DocDetails__c (AI data)
              └─ Case (linked)

Contact
  └─ 1:N → FinancialAccount
      ├─ Type (Loan, Savings, CreditCard)
      ├─ 1:N → FinancialAccountBalance
      │   ├─ Balance
      │   └─ LastUpdate__c
      └─ 1:N → FinancialAccountTransaction
          ├─ Status (Completed, Pending, Dispute)
          ├─ DisputeEligible
          └─ 1:1 → Document_Details__c
              └─ Case (dispute case)

FinancialAccount
  └─ 1:N → IssuedCard
      ├─ CardNumber_Last4__c
      └─ Status (Active, Blocked, Expired)
```

---

## Integration Points

### 1. Document AI Service
- **Purpose:** Automated document extraction
- **Authentication:** OAuth 2.0 tokens via OAuthTokenUtil
- **Endpoint:** Salesforce internal API
- **Features:**
  - Schema: Invoice_Schema
  - OCR + structured extraction
  - Handles PDFs, images
- **Error Handling:** Fallback to manual entry
- **Performance:** ~5-10 seconds per document

### 2. Messaging Channels
- **Embedded Messaging:** Website chat widget
- **WhatsApp Business:** Messaging via phone number
- **Facebook Messenger:** Direct messages from business page
- **Line:** LINE messaging platform
- **SMS/Text:** Standard SMS messaging
- **Apple Business Chat:** Apple Messages app

**Channel Integration:**
- MessagingEndUser maps external user to Contact
- MessagingSession tracks per-channel conversations
- Agent can switch channels seamlessly
- Message history preserved across channels

### 3. Service Cloud Voice
- **Purpose:** Enable voice calls from agent dashboard
- **Used By:** agent_schedule_call flow
- **Features:**
  - Outbound dialing
  - Callback scheduling
  - Call recording
  - IVR routing

### 4. Email Service
- **SMTP Provider:** Salesforce org native email
- **Limit:** 5,000 emails/day
- **Tracking:** Enhanced email capability
- **Templates:**
  - OTP_Verification_Email_HTML
  - Dispute_Confirmation_Email
  - Provisional_Credit_Email
  - Case_Assignment_Email

### 5. Named Credentials
- **DocumentAI_OAuth:** OAuth credentials for Document AI
- **Store:** Protected org-level storage
- **Rotation:** Manual (review security quarterly)

---

## Setup & Deployment

### Prerequisites
- Salesforce Financial Services Cloud org
- API version 66.0 or higher
- Document AI service subscription
- Service Cloud Voice (optional, for callbacks)

### Installation Steps

1. **Clone Repository**
   ```bash
   git clone <repo-url>
   cd hackathonAwtMumbai
   ```

2. **Authenticate with Org**
   ```bash
   sfdx force:auth:web:login -a Production
   ```

3. **Deploy Source**
   ```bash
   sfdx force:source:deploy -p force-app -u Production
   ```

4. **Create Named Credentials**
   - Go to Setup → Named Credentials
   - Create `DocumentAI_OAuth` with OAuth token endpoint
   - Grant permissions to Apex classes

5. **Configure Org Settings**
   - Enable Omnichannel Routing
   - Configure Queues for agent assignment
   - Set up email relay (if needed)

6. **Deploy Permission Sets**
   - Assign `FinSaarthi_Agent_User` to agents
   - Assign `FinSaarthi_Customer_User` to customer contacts

7. **Test Agent**
   - Navigate to Messaging Experience
   - Start conversation
   - Test OTP verification
   - Test transaction queries
   - Test dispute flow

### Configuration Files
- `force-app/main/default/bots/FinSaarthi/FinSaarthi.bot-meta.xml` - Bot configuration
- `sfdx-project.json` - SFDX project settings
- `config/project-scratch-def.json` - Scratch org definition

### Testing
```bash
npm test  # Run Jest tests for LWC components
sfdx force:apex:test:run -u Production  # Run Apex tests
```

### Common Issues & Troubleshooting

| Issue | Solution |
|-------|----------|
| OTP not received | Check email relay, verify contact email field |
| Document extraction fails | Verify Document AI OAuth token, check file format |
| Agent not responding | Check chat routing config, verify agent availability |
| Balance query returns null | Verify FinancialAccount relationship to Contact |

---

## Performance Optimization Tips

1. **Query Optimization:**
   - Use indexed fields (Contact__c, Date__c)
   - Add SOQL query filters for date ranges
   - Paginate transaction results (50/page)

2. **Flow Optimization:**
   - Use subflows for reusable logic
   - Batch process emails (EmailNotificationService)
   - Cache frequently accessed data

3. **Apex Optimization:**
   - Use bulkified operations
   - Implement governor limit checks
   - Use async processing for heavy operations

4. **Agent Performance:**
   - Minimize topic depth (max 3 levels)
   - Use rapid response templates
   - Cache variable values

---

## Security Considerations

### Data Protection
- **OTP Codes:** Encrypted at rest, 10-minute expiry
- **Card Numbers:** Last 4 digits only, never full PAN in logs
- **Transaction Details:** Only shown after OTP verification
- **Documents:** Classified as sensitive, access controlled

### Access Control
- **Field-level Security:** Hide financial fields from public users
- **Role-Based Access:** Agent queue based on department
- **IP Whitelisting:** For Document AI callbacks
- **Audit Trail:** All financial queries logged

### Compliance
- **PCI DSS:** No full card data stored
- **Data Residency:** Stays in configured region
- **GDPR:** Customer data deletion on request
- **SOX:** Financial transaction logging

---

## Monitoring & Maintenance

### Key Metrics to Monitor
- Agent response time (target: < 2 seconds)
- OTP delivery rate (target: > 99%)
- Document extraction success rate (target: > 95%)
- Dispute resolution time (target: < 24 hours)
- Human escalation rate (target: < 20%)

### Regular Tasks
- Review failed email logs (weekly)
- Clean up expired OTP records (daily)
- Validate Document AI token (monthly)
- Audit user access (quarterly)
- Performance tuning (monthly)

---

## Support & Contribution

For questions, issues, or feature requests, contact the development team or submit a GitHub issue.

**Last Updated:** May 2026  
**Version:** 1.0.0  
**Status:** Production Ready

---

*This is an AI-powered banking assistant built with Salesforce Agentforce for Financial Services Cloud organizations.*
