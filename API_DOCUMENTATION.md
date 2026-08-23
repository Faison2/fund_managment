# TSL Mobile App — API Documentation

> **Generated from source code** in `demo-tsl/tsl` (Flutter client).  
> This project does **not** define server routes — it **consumes** external TSL APIs.  
> All endpoints below were extracted from HTTP calls in the codebase.

---

## Table of Contents

1. [Base URLs & Environments](#base-urls--environments)
2. [Authentication](#authentication)
3. [Response Conventions](#response-conventions)
4. [FMS API — Fund Management (`/FMSAPI/Home`)](#fms-api--fund-management-fmsapihome)
5. [FMS API — Minor Accounts](#fms-api--minor-accounts)
6. [DSE API — Stock Trading (`/DSEAPI/Home`)](#dse-api--stock-trading-dseapihome)
7. [NIDA API — Identity Verification](#nida-api--identity-verification)
8. [Source File Index](#source-file-index)

---

## Base URLs & Environments

| Service | UAT | Production |
|---------|-----|------------|
| **FMS API** (funds, auth, accounts) | `https://portaluat.tsl.co.tz/FMSAPI/Home` | `https://portalprod.tsl.co.tz/FMSAPI/Home` |
| **FMS Minor Accounts** | — | `https://portalprod.tsl.co.tz/FMSAPI/MinorAccounts` |
| **DSE API** (trading) | `https://portaluat.tsl.co.tz/DSEAPI/Home` | *(not configured in app — hardcoded to UAT)* |
| **NIDA API** (ID verification) | — | `https://portalprod.tsl.co.tz/NIDAAPI/` |

**Environment switch:** `lib/config/environment_config.dart` — controls FMS base URL only.

> **Note:** Several DSE and NIDA endpoints are hardcoded to specific hosts regardless of `EnvironmentConfig`. See individual endpoint notes.

---

## Authentication

### FMS API (most endpoints)

Most FMS endpoints require service credentials in the JSON body:

```json
{
  "APIUsername": "<from EnvironmentConfig>",
  "APIPassword": "<from EnvironmentConfig>"
}
```

Configured in `lib/config/environment_config.dart` and exposed via `lib/constants/constants.dart`.

### User-scoped FMS calls

After login, many endpoints also require the user's **CDS number** (`cdsNumber` or `CDSNumber`).

### DSE API

Uses the user's **NIDA number** (`nidaNumber`, 20 digits) stored in secure storage after login/DSE verification. Some calls wrap the payload:

```json
{
  "payload": { "nidaNumber": "..." },
  "signature": ""
}
```

### NIDA API

Uses the applicant's **NIN** (20-digit National ID Number). No API username/password.

---

## Response Conventions

### FMS API

| Field | Type | Description |
|-------|------|-------------|
| `status` | `string` \| `number` | `"success"` or `200` on success |
| `statusDesc` | `string` | Human-readable message |
| `data` | `object` \| `array` | Response payload |

### DSE API

| Field | Type | Description |
|-------|------|-------------|
| `code` | `number` | `9000` = success |
| `message` | `string` | Error/success message |
| `data` | `object` \| `array` | Response payload |

### NIDA API

| Field | Type | Description |
|-------|------|-------------|
| `Success` | `boolean` | Request succeeded |
| `StatusCode` | `string` | `"00"` = verified, `"123"` = next question |
| `Message` | `string` | Error/info message |
| `Data` | `object` | Question or identity data |

---

## FMS API — Fund Management (`/FMSAPI/Home`)

Base: `{FMS_BASE}` = `EnvironmentConfig.apiBaseUrl`

All requests use `Content-Type: application/json` unless noted.

---

### Auth & User Management

#### `POST {FMS_BASE}/Userlogin`

User login.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "Username": "string",
  "Password": "string"
}
```

**Success response (`data`):**

| Field | Description |
|-------|-------------|
| `CDSNumber` | Client account number |
| `accountStatus` | Account status |
| `Email` | User email |
| `NIDA` | National ID number |

**Source:** `lib/features/auth/login/repository/repository.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/Userlogin" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "Username": "user@example.com",
    "Password": "user_password"
  }'
```

---

#### `POST {FMS_BASE}/UserSignUp`

Register a new mobile app user.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "Email": "string",
  "PhoneNumber": "string",
  "Password": "string",
  "Source": "MobileApp"
}
```

**Source:** `lib/features/auth/sign_up/signup.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/UserSignUp" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "Email": "newuser@example.com",
    "PhoneNumber": "+255712345678",
    "Password": "SecureP@ss123",
    "Source": "MobileApp"
  }'
```

---

#### `POST {FMS_BASE}/VerifyEmail`

Verify email with OTP after sign-up.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "Email": "string",
  "Code": "string"
}
```

**Source:** `lib/features/auth/email_verification/email_verification.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/VerifyEmail" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "Email": "user@example.com",
    "Code": "123456"
  }'
```

---

#### `POST {FMS_BASE}/ResendVerificationCode`

Resend email verification OTP.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "Email": "string"
}
```

**Source:** `lib/features/auth/email_verification/email_verification.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/ResendVerificationCode" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "Email": "user@example.com"
  }'
```

---

#### `POST {FMS_BASE}/RequestReset`

Request password-reset OTP.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "Email": "string"
}
```

**Source:** `lib/features/auth/forgot_password/forgot-password.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/RequestReset" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "Email": "user@example.com"
  }'
```

---

#### `POST {FMS_BASE}/ConfirmReset`

Confirm password reset with OTP.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "Email": "string",
  "Otp": "string",
  "NewPassword": "string"
}
```

**Source:** `lib/features/auth/forgot_password/forgot-password.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/ConfirmReset" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "Email": "user@example.com",
    "Otp": "654321",
    "NewPassword": "NewSecureP@ss123"
  }'
```

---

#### `POST {FMS_BASE}/ChangePassword`

Change password for logged-in user.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "Email": "string",
  "CurrentPassword": "string",
  "NewPassword": "string"
}
```

**Source:** `lib/features/profile/profile.dart`, `lib/features/settings/settings.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/ChangePassword" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "Email": "user@example.com",
    "CurrentPassword": "OldP@ss123",
    "NewPassword": "NewSecureP@ss123"
  }'
```

---

#### `POST {FMS_BASE}/UserBasicDetails`

Fetch user profile by CDS number. Does **not** require API credentials in some call sites.

**Request body:**

```json
{
  "CDSNumber": "string"
}
```

**Success response (`data`):**

| Field | Description |
|-------|-------------|
| `Names` | Full name |
| `Email` | Email address |
| `Mobile` | Phone number |
| `Add_1` | Physical address |

**Source:** `lib/features/dashboard/dashboard.dart`, `deposits.dart`, `signup.dart`, `profile.dart`, `trade/dashboard/drawer.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/UserBasicDetails" \
  -H "Content-Type: application/json" \
  -d '{
    "CDSNumber": "123456"
  }'
```

---

### Account Creation

#### `POST {FMS_BASE}/CreateAccount`

Create a new individual investment account.

**Request body** (key fields):

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "AccountType": "Individual",
  "Title": "string",
  "JointName": "",
  "FirstName": "string",
  "Surname": "string",
  "OtherNames": "string",
  "DOB": "YYYY-MM-DD",
  "BirthPlace": "string",
  "Gender": "string",
  "Occupation": "string",
  "Nationality": "string",
  "IdentificatinType": "string",
  "ID": "string",
  "IdentificationExpiryDate": "string",
  "IssuingAuthority": "string",
  "City": "string",
  "PhysicalAddress": "string",
  "Country": "string",
  "Email": "string",
  "MobileNumber": "string",
  "InvestmentPurpose": "string",
  "IncomeSource": "string",
  "InvestmentAccountType": "string",
  "InvestorType": "string",
  "Disclosure": "Yes|No",
  "PositionHeld": "string",
  "BankType": "string",
  "BankAccountNumber": "string",
  "BankAccountName": "string",
  "BankName": "string",
  "BankBranch": "string",
  "BankSwiftCode": "string",
  "BankAddress": "string",
  "InitialAmountInvested": "string",
  "AmountSuppliedIn": "string",
  "ServiceRequired": "string",
  "InvestmentPeriod": "string",
  "RiskTolerance": "string",
  "Charge": "0"
}
```

**Success response (`data.CDSNumber`):** New account CDS number.

**Source:** `lib/features/accounts/api_service.dart`, `individual_account.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/CreateAccount" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "AccountType": "Individual",
    "Title": "Mr",
    "JointName": "",
    "FirstName": "John",
    "Surname": "Doe",
    "OtherNames": "",
    "DOB": "1990-05-15",
    "BirthPlace": "Dar es Salaam",
    "Gender": "Male",
    "Occupation": "Engineer",
    "Nationality": "Tanzanian",
    "IdentificatinType": "NIDA",
    "ID": "12345678901234567890",
    "IdentificationExpiryDate": "2030-12-31",
    "IssuingAuthority": "NIDA",
    "City": "Dar es Salaam",
    "PhysicalAddress": "123 Test Street",
    "Country": "Tanzania",
    "Email": "john.doe@example.com",
    "MobileNumber": "+255712345678",
    "InvestmentPurpose": "Wealth creation",
    "IncomeSource": "Employment",
    "InvestmentAccountType": "Individual",
    "InvestorType": "Individual",
    "Disclosure": "Yes",
    "PositionHeld": "Engineer",
    "BankType": "Commercial",
    "BankAccountNumber": "1234567890",
    "BankAccountName": "John Doe",
    "BankName": "CRDB Bank",
    "BankBranch": "Kivukoni",
    "BankSwiftCode": "CORBTZTZ",
    "BankAddress": "Dar es Salaam",
    "InitialAmountInvested": "100000",
    "AmountSuppliedIn": "TZS",
    "ServiceRequired": "All",
    "InvestmentPeriod": "5 Years",
    "RiskTolerance": "Medium",
    "Charge": "0"
  }'
```

---

#### `POST {FMS_BASE}/CreateAccountEXISTSING`

Register an existing TSL client for mobile access.

**Request body** (includes all KYC fields plus):

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "Source": "MobileApp",
  "myExistingCDS": "string",
  "Password": "string",
  "IDUpload": "base64-string",
  "Content_Type": "image/jpeg"
}
```

**Source:** `lib/features/auth/sign_up/signup.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/CreateAccountEXISTSING" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "Source": "MobileApp",
    "myExistingCDS": "123456",
    "Password": "SecureP@ss123",
    "IDUpload": "base64_encoded_image_string_here",
    "Content_Type": "image/jpeg"
  }'
```

---

#### `POST {FMS_BASE}/CreateSubAccounts`

Subscribe to fund(s) under an existing CDS account.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "cdsNo": "string",
  "SubAccountsList": [
    {
      "Funding_Code": "string",
      "Funding_Name": "string"
    }
  ]
}
```

**Source:** `lib/features/funds/repository/repository.dart`, `individual_account.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/CreateSubAccounts" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "cdsNo": "123456",
    "SubAccountsList": [
      {
        "Funding_Code": "FUND001",
        "Funding_Name": "Growth Fund"
      },
      {
        "Funding_Code": "FUND002",
        "Funding_Name": "Income Fund"
      }
    ]
  }'
```

---

#### `POST {FMS_BASE}/GetBanks`

List available banks for account setup.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string"
}
```

**Response items:**

| Field | Description |
|-------|-------------|
| `bankName` | Bank name |
| `bankCode` | Bank code |
| `bicCode` | BIC/SWIFT code |

**Source:** `lib/features/accounts/api_service/bank_controller.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/GetBanks" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password"
  }'
```

---

### Funds & Portfolio

#### `POST {FMS_BASE}/GetFunds`

List available investment funds.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string"
}
```

**Source:** `lib/features/funds/repository/repository.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/GetFunds" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password"
  }'
```

---

#### `POST {FMS_BASE}/GetFundsDetailed`

Detailed portfolio holdings for a CDS account.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "cdsNumber": "string"
}
```

**Success response (`data.funds`):** Array of fund positions with `fundName`, `fundCode`, `portfolioValue`, `investorUnits`, etc.

**Source:** `homescreen.dart`, `portfolio.dart`, `client_statement.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/GetFundsDetailed" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "cdsNumber": "123456"
  }'
```

---

#### `POST {FMS_BASE}/GetTransactions`

Transaction history for a specific fund.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "cdsNumber": "string",
  "Fund": "string"
}
```

**Source:** `homescreen.dart`, `client_statement.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/GetTransactions" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "cdsNumber": "123456",
    "Fund": "FUND001"
  }'
```

---

#### `POST {FMS_BASE}/GetAvailableBalance`

Available balance/units for withdrawal.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "cdsNumber": "string",
  "Fund": "string"
}
```

**Success response (`data.funds[0]`):**

| Field | Description |
|-------|-------------|
| `portfolioValue` | Available cash value |
| `investorUnits` | Available units |

**Source:** `lib/features/withdrawal/view/withdrawal_page.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/GetAvailableBalance" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "cdsNumber": "123456",
    "Fund": "FUND001"
  }'
```

---

### Deposits & Withdrawals

#### `POST {FMS_BASE}/Deposit`

Initiate a mobile-money deposit.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "cdsNumber": "string",
  "PhoneNumber": "string",
  "Fund": "string",
  "Amount": "string",
  "WalletProvider": "string"
}
```

**Source:** `lib/features/deposits/view/deposits.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/Deposit" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "cdsNumber": "123456",
    "PhoneNumber": "+255712345678",
    "Fund": "FUND001",
    "Amount": "50000",
    "WalletProvider": "M-Pesa"
  }'
```

---

#### `POST {FMS_BASE}/Redeem`

Initiate a withdrawal/redemption.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "cdsNumber": "string",
  "PhoneNumber": "string",
  "Fund": "string",
  "Amount": "string"
}
```

**Source:** `lib/features/withdrawal/view/withdrawal_page.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/Redeem" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "cdsNumber": "123456",
    "PhoneNumber": "+255712345678",
    "Fund": "FUND001",
    "Amount": "25000"
  }'
```

---

### SMA (Separately Managed Accounts)

#### `POST {FMS_BASE}/GetSMAPortfolios`

List SMA portfolios for a CDS account.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "cdsNumber": "string"
}
```

**Source:** `lib/features/dashboard/homescreen.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/GetSMAPortfolios" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "cdsNumber": "123456"
  }'
```

---

#### `POST {FMS_BASE}/GetSMAInvestments`

SMA investment details and cash balance.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "cdsNumber": "string"
}
```

**Success response (`data`):**

| Field | Description |
|-------|-------------|
| `cdsNumber` | CDS number |
| `cashBal` | Cash balance |
| `totalPortfolioValue` | Total SMA portfolio value |
| `smaInvestments` | Array of investment transactions |

**Source:** `homescreen.dart`, `sma.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/GetSMAInvestments" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "cdsNumber": "123456"
  }'
```

---

#### `POST {FMS_BASE}/GetSMACashTransactions`

SMA cash transaction history.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "cdsNumber": "string"
}
```

**Source:** `homescreen.dart`, `sma.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/FMSAPI/Home/GetSMACashTransactions" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "cdsNumber": "123456"
  }'
```

---

## FMS API — Minor Accounts

Base: `https://portalprod.tsl.co.tz/FMSAPI/MinorAccounts` *(hardcoded to production)*

#### `POST /MinorAccounts/GetLinkedMinors`

Get minor accounts linked to a guardian's CDS number.

**Request body:**

```json
{
  "APIUsername": "string",
  "APIPassword": "string",
  "cdsNumber": "string"
}
```

**Source:** `lib/features/minor_accont/minor_dashboard.dart`

```bash
curl -X POST "https://portalprod.tsl.co.tz/FMSAPI/MinorAccounts/GetLinkedMinors" \
  -H "Content-Type: application/json" \
  -d '{
    "APIUsername": "your_api_username",
    "APIPassword": "your_api_password",
    "cdsNumber": "123456"
  }'
```

---

## DSE API — Stock Trading (`/DSEAPI/Home`)

Base (in app): `https://portaluat.tsl.co.tz/DSEAPI/Home` *(hardcoded to UAT)*

All DSE POST requests use:

```
Content-Type: application/json
Accept: application/json
User-Agent: DSEApp/1.0 (Flutter; Dart)
```

Success is indicated by `code: 9000`.

---

### Account & Verification

#### `GET /Home/CheckUserExistsByFmsId?fms_id={nida}`

Check if a DSE trading account exists for the logged-in user's FMS/NIDA ID.

**Query params:**

| Param | Description |
|-------|-------------|
| `fms_id` | NIDA from login session |

**Source:** `lib/features/trade/landing/dselanding.dart`

```bash
curl -X GET "https://portaluat.tsl.co.tz/DSEAPI/Home/CheckUserExistsByFmsId?fms_id=12345678901234567890" \
  -H "Accept: application/json"
```

---

#### `POST /Home/GetAccountDetails`

Verify NIDA and fetch DSE account details.

**Request body:**

```json
{
  "payload": {
    "nidaNumber": "string",
    "fmsID": "string"
  },
  "signature": ""
}
```

**Success response (`data`):** Includes `canTrade` (boolean), account profile fields.

**Source:** `lib/features/trade/landing/dselanding.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/DSEAPI/Home/GetAccountDetails" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "payload": {
      "nidaNumber": "12345678901234567890",
      "fmsID": "123456"
    },
    "signature": ""
  }'
```

---

#### `POST /Home/CreateAccount`

Create a new DSE trading account.

**Request body:**

```json
{
  "payload": {
    "fmsID": "string",
    "clientType": "string",
    "brokerRef": "string",
    "firstName": "string",
    "middleName": "string",
    "lastName": "string",
    "otherNames": "string",
    "gender": "string",
    "nationality": "string",
    "nidaNumber": "string",
    "dob": "YYYY-MM-DD",
    "email": "string",
    "phoneNumber": "string",
    "country": "string",
    "region": "string",
    "placeOfBirth": "string",
    "birthDistrict": "string",
    "birthWard": "string",
    "residentRegion": "string",
    "residentDistrict": "string",
    "residentVillage": "string",
    "residentHouseNo": "string",
    "residentPostCode": "string",
    "physicalAddress": "string",
    "bankAccountNo": "string",
    "branchName": "string",
    "bic": "string"
  },
  "signature": ""
}
```

**Source:** `lib/features/trade/auth/account_creation.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/DSEAPI/Home/CreateAccount" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "payload": {
      "fmsID": "123456",
      "clientType": "Individual",
      "brokerRef": "BRK001",
      "firstName": "John",
      "middleName": "",
      "lastName": "Doe",
      "otherNames": "",
      "gender": "Male",
      "nationality": "Tanzanian",
      "nidaNumber": "12345678901234567890",
      "dob": "1990-05-15",
      "email": "john.doe@example.com",
      "phoneNumber": "+255712345678",
      "country": "Tanzania",
      "region": "Dar es Salaam",
      "placeOfBirth": "Dar es Salaam",
      "birthDistrict": "Kinondoni",
      "birthWard": "Mikocheni",
      "residentRegion": "Dar es Salaam",
      "residentDistrict": "Kinondoni",
      "residentVillage": "Mikocheni",
      "residentHouseNo": "123",
      "residentPostCode": "35100",
      "physicalAddress": "123 Test Street",
      "bankAccountNo": "1234567890",
      "branchName": "Kivukoni",
      "bic": "CORBTZTZ"
    },
    "signature": ""
  }'
```

---

### Market Data

#### `POST /Home/GetMarketWatch`

Live market watch / securities list.

**Request body (flat):**

```json
{
  "nidaNumber": "string",
  "signature": ""
}
```

**Source:** `buy.dart`, `sell.dart`, `market_watch.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/DSEAPI/Home/GetMarketWatch" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "nidaNumber": "12345678901234567890",
    "signature": ""
  }'
```

---

### Portfolio & Holdings

#### `POST /Home/GetInvestorHoldings`

Investor stock holdings.

**Request body (wrapped):**

```json
{
  "payload": { "nidaNumber": "string" },
  "signature": ""
}
```

**Source:** `trade_dashboard.dart`, `trade.dart`, `sell.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/DSEAPI/Home/GetInvestorHoldings" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "payload": {
      "nidaNumber": "12345678901234567890"
    },
    "signature": ""
  }'
```

---

#### `POST /Home/GetPortfolio`

Full DSE portfolio with positions.

**Request body (wrapped):**

```json
{
  "payload": { "nidaNumber": "string" },
  "signature": ""
}
```

**Source:** `lib/features/trade/dashboard/trade_dashboard.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/DSEAPI/Home/GetPortfolio" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "payload": {
      "nidaNumber": "12345678901234567890"
    },
    "signature": ""
  }'
```

---

### Orders

#### `POST /Home/GetBuyOrders`

Buy order history.

**Request body:**

```json
{
  "nidaNumber": "string",
  "startDate": "YYYY-MM-DD",
  "endDate": "YYYY-MM-DD",
  "orderStatus": "string",
  "signature": ""
}
```

**Source:** `trade_dashboard.dart`, `my_orders.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/DSEAPI/Home/GetBuyOrders" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "nidaNumber": "12345678901234567890",
    "startDate": "2026-01-01",
    "endDate": "2026-08-20",
    "orderStatus": "All",
    "signature": ""
  }'
```

---

#### `POST /Home/GetSellOrders`

Sell order history. Same request body as `GetBuyOrders`.

**Source:** `trade_dashboard.dart`, `my_orders.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/DSEAPI/Home/GetSellOrders" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "nidaNumber": "12345678901234567890",
    "startDate": "2026-01-01",
    "endDate": "2026-08-20",
    "orderStatus": "All",
    "signature": ""
  }'
```

---

#### `POST /Home/BuyShares`

Place a buy order.

**Request body:**

```json
{
  "nidaNumber": "string",
  "price": "number",
  "securityReference": "string",
  "shares": "number",
  "signature": ""
}
```

**Source:** `buy.dart`, `trade.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/DSEAPI/Home/BuyShares" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "nidaNumber": "12345678901234567890",
    "price": 1500.00,
    "securityReference": "SEL001",
    "shares": 100,
    "signature": ""
  }'
```

---

#### `POST /Home/SellShares`

Place a sell order. Same request body as `BuyShares`.

**Source:** `sell.dart`, `trade.dart`

```bash
curl -X POST "https://portaluat.tsl.co.tz/DSEAPI/Home/SellShares" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{
    "nidaNumber": "12345678901234567890",
    "price": 1600.00,
    "securityReference": "SEL001",
    "shares": 50,
    "signature": ""
  }'
```

---

## NIDA API — Identity Verification

Base: `https://portalprod.tsl.co.tz/NIDAAPI/` *(hardcoded to production)*

Used during individual account creation for NIDA-based identity verification.

---

#### `POST /NIDAAPI/?action=GetQuestions`

Fetch verification question for a NIN.

**Request body:**

```json
{
  "nin": "string"
}
```

**Success response (`Data`):**

| Field | Description |
|-------|-------------|
| `QuestionCode` | Question identifier |
| `en_question` | Question in English |
| `sw_question` | Question in Swahili |

**Source:** `lib/features/accounts/individual_account.dart`

```bash
curl -X POST "https://portalprod.tsl.co.tz/NIDAAPI/?action=GetQuestions" \
  -H "Content-Type: application/json" \
  -d '{
    "nin": "12345678901234567890"
  }'
```

---

#### `POST /NIDAAPI/?action=SubmitAnswer`

Submit answer to NIDA verification question.

**Request body:**

```json
{
  "nin": "string",
  "rqCode": "string",
  "answer": "string"
}
```

**Status codes:**

| `StatusCode` | Meaning |
|--------------|---------|
| `"00"` | Verified — identity data returned in `Data` |
| `"123"` | Wrong answer flow — next question in `Data` |

**Source:** `lib/features/accounts/individual_account.dart`

```bash
curl -X POST "https://portalprod.tsl.co.tz/NIDAAPI/?action=SubmitAnswer" \
  -H "Content-Type: application/json" \
  -d '{
    "nin": "12345678901234567890",
    "rqCode": "Q001",
    "answer": "Dar es Salaam"
  }'
```

---

## Source File Index

| API group | Primary source files |
|-----------|---------------------|
| Environment config | `lib/config/environment_config.dart`, `lib/constants/constants.dart` |
| Login / auth | `lib/features/auth/login/repository/repository.dart` |
| Sign-up | `lib/features/auth/sign_up/signup.dart` |
| Email verification | `lib/features/auth/email_verification/email_verification.dart` |
| Password reset | `lib/features/auth/forgot_password/forgot-password.dart` |
| Account creation | `lib/features/accounts/api_service.dart`, `individual_account.dart` |
| Banks | `lib/features/accounts/api_service/bank_controller.dart` |
| Funds | `lib/features/funds/repository/repository.dart` |
| Dashboard / portfolio | `lib/features/dashboard/homescreen.dart`, `portfolio.dart` |
| Deposits | `lib/features/deposits/view/deposits.dart` |
| Withdrawals | `lib/features/withdrawal/view/withdrawal_page.dart` |
| Statements | `lib/features/statement/client_statement.dart` |
| SMA | `lib/features/sma/sma.dart` |
| Minor accounts | `lib/features/minor_accont/minor_dashboard.dart` |
| DSE trading | `lib/features/trade/**/*.dart` |
| NIDA verification | `lib/features/accounts/individual_account.dart` |

---

## Endpoint Summary (Quick Reference)

| # | Method | Endpoint | Service |
|---|--------|----------|---------|
| 1 | POST | `/Userlogin` | FMS |
| 2 | POST | `/UserSignUp` | FMS |
| 3 | POST | `/VerifyEmail` | FMS |
| 4 | POST | `/ResendVerificationCode` | FMS |
| 5 | POST | `/RequestReset` | FMS |
| 6 | POST | `/ConfirmReset` | FMS |
| 7 | POST | `/ChangePassword` | FMS |
| 8 | POST | `/UserBasicDetails` | FMS |
| 9 | POST | `/CreateAccount` | FMS |
| 10 | POST | `/CreateAccountEXISTSING` | FMS |
| 11 | POST | `/CreateSubAccounts` | FMS |
| 12 | POST | `/GetBanks` | FMS |
| 13 | POST | `/GetFunds` | FMS |
| 14 | POST | `/GetFundsDetailed` | FMS |
| 15 | POST | `/GetTransactions` | FMS |
| 16 | POST | `/GetAvailableBalance` | FMS |
| 17 | POST | `/Deposit` | FMS |
| 18 | POST | `/Redeem` | FMS |
| 19 | POST | `/GetSMAPortfolios` | FMS |
| 20 | POST | `/GetSMAInvestments` | FMS |
| 21 | POST | `/GetSMACashTransactions` | FMS |
| 22 | POST | `/MinorAccounts/GetLinkedMinors` | FMS |
| 23 | GET | `/CheckUserExistsByFmsId` | DSE |
| 24 | POST | `/GetAccountDetails` | DSE |
| 25 | POST | `/CreateAccount` | DSE |
| 26 | POST | `/GetMarketWatch` | DSE |
| 27 | POST | `/GetInvestorHoldings` | DSE |
| 28 | POST | `/GetPortfolio` | DSE |
| 29 | POST | `/GetBuyOrders` | DSE |
| 30 | POST | `/GetSellOrders` | DSE |
| 31 | POST | `/BuyShares` | DSE |
| 32 | POST | `/SellShares` | DSE |
| 33 | POST | `/NIDAAPI/?action=GetQuestions` | NIDA |
| 34 | POST | `/NIDAAPI/?action=SubmitAnswer` | NIDA |

**Total: 34 API endpoints** used by this mobile app.

---

*Last generated: August 20, 2026 — from static analysis of the Flutter codebase.*
