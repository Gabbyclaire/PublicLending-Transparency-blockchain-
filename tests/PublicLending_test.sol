// SPDX-License-Identifier: GPL-3.0
pragma solidity >=0.8.20 <0.9.0;

import "remix_tests.sol";                 // Remix's Assert library
import "../contracts/PublicLending.sol";  // the contract under test
import "../contracts/Outsider.sol";       // helper that acts as a non-admin wallet

contract PublicLendingTest {

    PublicLending lending;
    Outsider outsider;

    // Runs before every test, so each test starts with a fresh, empty contract.
    // The test contract deploys the lending contract, so it is the admin.
    function beforeEach() public {
        lending = new PublicLending();
        outsider = new Outsider();
    }

    // ---------- Helpers (internal, so Remix does not treat them as tests) ----------

    function _status(uint id) internal view returns (uint) {
        (, , , , , , PublicLending.Status s) = lending.loans(id);
        return uint(s);
    }

    function _repaid(uint id) internal view returns (uint) {
        (, , , , , uint r, ) = lending.loans(id);
        return r;
    }

    // Status numbers: 0 Applied, 1 Approved, 2 Disbursed, 3 Repaid, 4 Defaulted

    // ---------- Setup ----------

    function testAdminIsDeployer() public {
        Assert.equal(lending.admin(), address(this), "Deployer should be the admin");
    }

    function testStartsEmpty() public {
        Assert.equal(lending.loanCount(), 0, "A new contract should have no loans");
    }

    // ---------- Applying ----------

    function testApplyCreatesLoan() public {
        lending.applyForLoan(5000);
        Assert.equal(lending.loanCount(), 1, "Loan count should be 1");

        (uint id, address borrower, uint amount, , , , ) = lending.loans(1);
        Assert.equal(id, 1, "Loan ID should be 1");
        Assert.equal(borrower, address(this), "Borrower should be the applicant");
        Assert.equal(amount, 5000, "Amount should be 5000");
        Assert.equal(_status(1), 0, "Status should be Applied (0)");
    }

    function testApplyRejectsZeroAmount() public {
        try lending.applyForLoan(0) {
            Assert.ok(false, "A zero amount should be rejected");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Amount must be more than 0", "Wrong error message");
        } catch {
            Assert.ok(false, "Failed for an unexpected reason");
        }
    }

    function testAnyoneCanApply() public {
        outsider.applyAs(lending, 7000);
        (, address borrower, , , , , ) = lending.loans(1);
        Assert.equal(borrower, address(outsider), "Borrower should be the outsider");
    }

    // ---------- Approving ----------

    function testApproveSetsTermsAndStatus() public {
        lending.applyForLoan(5000);
        lending.approveLoan(1, 5, 30);

        (, , , uint rate, uint due, , ) = lending.loans(1);
        Assert.equal(rate, 5, "Interest rate should be 5");
        Assert.ok(due > block.timestamp, "Due date should be in the future");
        Assert.equal(_status(1), 1, "Status should be Approved (1)");
    }

    function testNonAdminCannotApprove() public {
        lending.applyForLoan(5000);
        bool worked = outsider.tryApprove(lending, 1);
        Assert.ok(!worked, "A non-admin must not be able to approve");
        Assert.equal(_status(1), 0, "Loan should still be Applied");
    }

    function testCannotApproveTwice() public {
        lending.applyForLoan(5000);
        lending.approveLoan(1, 5, 30);
        try lending.approveLoan(1, 9, 10) {
            Assert.ok(false, "A second approval should be rejected");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Loan is not in Applied stage", "Wrong error message");
        } catch {
            Assert.ok(false, "Failed for an unexpected reason");
        }
    }

    function testCannotApproveMissingLoan() public {
        try lending.approveLoan(99, 5, 30) {
            Assert.ok(false, "Approving a loan that does not exist should be rejected");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Loan does not exist", "Wrong error message");
        } catch {
            Assert.ok(false, "Failed for an unexpected reason");
        }
    }

    // ---------- Disbursing ----------

    function testDisburseMovesToDisbursed() public {
        lending.applyForLoan(5000);
        lending.approveLoan(1, 5, 30);
        lending.disburseLoan(1);
        Assert.equal(_status(1), 2, "Status should be Disbursed (2)");
    }

    function testCannotDisburseBeforeApproval() public {
        lending.applyForLoan(5000);
        try lending.disburseLoan(1) {
            Assert.ok(false, "Disbursing an unapproved loan should be rejected");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Loan is not approved", "Wrong error message");
        } catch {
            Assert.ok(false, "Failed for an unexpected reason");
        }
    }

    // ---------- Repayments ----------

    function testTotalOwedIncludesInterest() public {
        lending.applyForLoan(10000);
        lending.approveLoan(1, 8, 30);
        Assert.equal(lending.totalOwed(1), 10800, "10000 at 8% should be 10800");
    }

    function testPartialRepaymentKeepsLoanOpen() public {
        lending.applyForLoan(5000);
        lending.approveLoan(1, 5, 30);
        lending.disburseLoan(1);
        lending.recordRepayment(1, 2000);
        Assert.equal(_repaid(1), 2000, "Repaid should be 2000");
        Assert.equal(_status(1), 2, "Loan should still be Disbursed (2)");
    }

    function testFullRepaymentMarksRepaid() public {
        lending.applyForLoan(5000);
        lending.approveLoan(1, 5, 30);
        lending.disburseLoan(1);
        lending.recordRepayment(1, 2000);
        lending.recordRepayment(1, 3250);
        Assert.equal(_repaid(1), 5250, "Repaid should be 5250");
        Assert.equal(_status(1), 3, "Status should be Repaid (3)");
    }

    function testCannotRepayBeforeDisbursement() public {
        lending.applyForLoan(5000);
        lending.approveLoan(1, 5, 30);
        try lending.recordRepayment(1, 1000) {
            Assert.ok(false, "Repaying an unpaid-out loan should be rejected");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Loan is not active", "Wrong error message");
        } catch {
            Assert.ok(false, "Failed for an unexpected reason");
        }
    }

    // ---------- Defaulting ----------

    function testCannotDefaultBeforeDueDate() public {
        lending.applyForLoan(5000);
        lending.approveLoan(1, 5, 30);
        lending.disburseLoan(1);
        try lending.markDefaulted(1) {
            Assert.ok(false, "Defaulting before the due date should be rejected");
        } catch Error(string memory reason) {
            Assert.equal(reason, "Not yet due", "Wrong error message");
        } catch {
            Assert.ok(false, "Failed for an unexpected reason");
        }
    }
}