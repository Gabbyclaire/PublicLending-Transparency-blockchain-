# PublicLending-Transparency-blockchain-

A blockchain-based smart contract and dashboard prototype designed to bring public accountability and immutable record-keeping to government and public-sector lending programs (such as youth enterprise funds, SME revolving funds, and public grants).

---

## Problem Statement
Traditional public lending programs rely on centralized databases and spreadsheets that citizens cannot easily verify, and where records can be altered or deleted without a clear audit trail. **PublicLend Transparency** records every stage of a loan on the Ethereum blockchain so that loan approvals, interest rates, disbursements, repayments, and defaults are permanently visible and verifiable by anyone.

---

## Key Features
* **Strict Loan Lifecycle:** Enforces state transitions across five stages: `Applied` → `Approved` → `Disbursed` → `Repaid` or `Defaulted`.
* **Role-Based Access Control:** Allows any citizen or business to apply for a loan while restricting approvals, disbursements, repayment logging, and default marking strictly to the authorized government `admin`.
* **Automated Interest Calculation:** Computes total repayment amounts (`principal + interest`) on-chain and automatically transitions a loan to `Repaid` once the full balance is cleared.
* **Immutable Audit Trail:** Emits permanent blockchain events (`LoanApplied`, `LoanApproved`, `LoanDisbursed`, `RepaymentMade`, `LoanDefaulted`) for every state change.
* **Automated Unit Testing:** Includes 15 Solidity unit tests verifying both valid workflows and rejected unauthorized/out-of-order actions.
* **Citizen & Admin Dashboard Prototype:** An interactive HTML interface demonstrating the public loan register, repayment progress bars, event audit feed, and admin controls.

---

## Repository Structure

```text
PublicLend-Transparency/
├── contracts/
│   ├── PublicLending.sol        # Core smart contract managing loan lifecycle and audit events
│   └── Outsider.sol             # Helper contract simulating a non-admin wallet for unit testing
├── tests/
│   └── PublicLending_test.sol   # 15 automated unit tests written for Remix Solidity Unit Testing
├── frontend/
│   └── index.html               # Interactive HTML prototype simulating the public & admin portal
└── README.md                    # Project documentation
