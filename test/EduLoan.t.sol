// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Test, console} from "forge-std/Test.sol";
import {EduLoan} from "../src/EduLoan.sol";

contract EduLoanTest is Test {
    EduLoan public eduLoan;

    address public admin;
    address public alice;
    address public bob;

    uint256 public constant LOAN_AMOUNT = 1 ether;
    string public constant LOAN_PURPOSE = "SPP Semester 5";

    // ============================================
    // SETUP
    // ============================================

    function setUp() public {
        admin = address(this);
        alice = makeAddr("alice");
        bob = makeAddr("bob");

        eduLoan = new EduLoan();

        vm.deal(alice, 100 ether);
        vm.deal(bob, 100 ether);
        vm.deal(admin, 100 ether);
    }

    receive() external payable {}

    // ============================================
    // HELPER FUNCTIONS
    // ============================================

    function _setupActiveLoan() internal {
        eduLoan.depositFunds{value: 10 ether}();
        vm.prank(alice);
        eduLoan.applyLoan(LOAN_AMOUNT, LOAN_PURPOSE);
        eduLoan.approveLoan(1);
        eduLoan.disburseLoan(1);
    }

    // ============================================
    // CONSTRUCTOR TESTS
    // ============================================

    function test_ConstructorSetsAdmin() public view {
        assertEq(eduLoan.admin(), admin);
    }

    function test_InitialLoanCounterIsZero() public view {
        assertEq(eduLoan.getTotalLoans(), 0);
    }

    // ============================================
    // DEPOSIT FUNDS TESTS
    // ============================================

    function test_DepositFunds() public {
        eduLoan.depositFunds{value: 10 ether}();
        assertEq(eduLoan.getContractBalance(), 10 ether);
    }

    function test_DepositFundsEmitsEvent() public {
        vm.expectEmit(true, false, false, true);
        emit EduLoan.FundsDeposited(admin, 10 ether);
        eduLoan.depositFunds{value: 10 ether}();
    }

    function test_RevertWhen_DepositZero() public {
        vm.expectRevert("Deposit harus lebih dari 0!");
        eduLoan.depositFunds{value: 0}();
    }

    function test_RevertWhen_NonAdminDeposits() public {
        vm.prank(alice);
        vm.expectRevert("Hanya admin!");
        eduLoan.depositFunds{value: 1 ether}();
    }

    // ============================================
    // WITHDRAW FUNDS TESTS
    // ============================================

    function test_WithdrawFunds() public {
        eduLoan.depositFunds{value: 10 ether}();
        uint256 balanceBefore = admin.balance;

        eduLoan.withdrawFunds(5 ether);

        assertEq(eduLoan.getContractBalance(), 5 ether);
        assertEq(admin.balance, balanceBefore + 5 ether);
    }

    function test_RevertWhen_WithdrawInsufficientBalance() public {
        eduLoan.depositFunds{value: 1 ether}();
        vm.expectRevert("Saldo tidak cukup!");
        eduLoan.withdrawFunds(10 ether);
    }

    // ============================================
    // APPLY LOAN TESTS
    // ============================================

    function test_ApplyLoan() public {
        vm.prank(alice);
        eduLoan.applyLoan(LOAN_AMOUNT, LOAN_PURPOSE);

        assertEq(eduLoan.getTotalLoans(), 1);

        EduLoan.Loan memory loan = eduLoan.getLoanDetails(1);
        assertEq(loan.borrower, alice);
        assertEq(loan.principalAmount, LOAN_AMOUNT);
        assertEq(uint256(loan.status), uint256(EduLoan.LoanStatus.Pending));

        uint256 expectedTotal = LOAN_AMOUNT + (LOAN_AMOUNT * 500 / 10000);
        assertEq(loan.totalAmount, expectedTotal);
    }

    function test_ApplyLoanEmitsEvent() public {
        vm.expectEmit(true, true, false, true);
        emit EduLoan.LoanApplied(1, alice, LOAN_AMOUNT, LOAN_PURPOSE);

        vm.prank(alice);
        eduLoan.applyLoan(LOAN_AMOUNT, LOAN_PURPOSE);
    }

    function test_RevertWhen_LoanTooSmall() public {
        vm.prank(alice);
        vm.expectRevert("Pinjaman terlalu kecil! Min 0.01 ETH");
        eduLoan.applyLoan(0.001 ether, LOAN_PURPOSE);
    }

    function test_RevertWhen_LoanTooBig() public {
        vm.prank(alice);
        vm.expectRevert("Pinjaman terlalu besar! Max 10 ETH");
        eduLoan.applyLoan(11 ether, LOAN_PURPOSE);
    }

    // ============================================
    // APPROVE LOAN TESTS
    // ============================================

    function test_ApproveLoan() public {
        vm.prank(alice);
        eduLoan.applyLoan(LOAN_AMOUNT, LOAN_PURPOSE);

        eduLoan.approveLoan(1);

        EduLoan.Loan memory loan = eduLoan.getLoanDetails(1);
        assertEq(uint256(loan.status), uint256(EduLoan.LoanStatus.Approved));
    }

    function test_RevertWhen_NonAdminApproves() public {
        vm.prank(alice);
        eduLoan.applyLoan(LOAN_AMOUNT, LOAN_PURPOSE);

        vm.prank(bob);
        vm.expectRevert("Hanya admin!");
        eduLoan.approveLoan(1);
    }

    // ============================================
    // REJECT LOAN TESTS
    // ============================================

    function test_RejectLoan() public {
        vm.prank(alice);
        eduLoan.applyLoan(LOAN_AMOUNT, LOAN_PURPOSE);

        eduLoan.rejectLoan(1, "Dokumen tidak lengkap");

        EduLoan.Loan memory loan = eduLoan.getLoanDetails(1);
        assertEq(uint256(loan.status), uint256(EduLoan.LoanStatus.Rejected));
    }

    // ============================================
    // DISBURSE LOAN TESTS
    // ============================================

    function test_DisburseLoan() public {
        eduLoan.depositFunds{value: 10 ether}();

        vm.prank(alice);
        eduLoan.applyLoan(LOAN_AMOUNT, LOAN_PURPOSE);
        eduLoan.approveLoan(1);

        uint256 aliceBalanceBefore = alice.balance;
        eduLoan.disburseLoan(1);

        assertEq(alice.balance, aliceBalanceBefore + LOAN_AMOUNT);

        EduLoan.Loan memory loan = eduLoan.getLoanDetails(1);
        assertEq(uint256(loan.status), uint256(EduLoan.LoanStatus.Active));
    }

    function test_RevertWhen_DisburseInsufficientFunds() public {
        vm.prank(alice);
        eduLoan.applyLoan(LOAN_AMOUNT, LOAN_PURPOSE);
        eduLoan.approveLoan(1);

        vm.expectRevert("Saldo contract tidak cukup!");
        eduLoan.disburseLoan(1);
    }

    // ============================================
    // MAKE PAYMENT TESTS
    // ============================================

    function test_MakePayment() public {
        _setupActiveLoan();

        vm.prank(alice);
        eduLoan.makePayment{value: 0.5 ether}(1);

        EduLoan.Loan memory loan = eduLoan.getLoanDetails(1);
        assertEq(loan.amountRepaid, 0.5 ether);
    }

    function test_MakePaymentFullRepayment() public {
        _setupActiveLoan();

        EduLoan.Loan memory loan = eduLoan.getLoanDetails(1);

        vm.prank(alice);
        eduLoan.makePayment{value: loan.totalAmount}(1);

        EduLoan.Loan memory loanAfter = eduLoan.getLoanDetails(1);
        assertEq(uint256(loanAfter.status), uint256(EduLoan.LoanStatus.Repaid));
    }

    function test_RevertWhen_NonBorrowerPays() public {
        _setupActiveLoan();

        vm.prank(bob);
        vm.expectRevert("Bukan borrower!");
        eduLoan.makePayment{value: 0.5 ether}(1);
    }

    // ============================================
    // CHECK DEFAULT TESTS
    // ============================================

    function test_CheckDefault() public {
        _setupActiveLoan();

        vm.warp(block.timestamp + 365 days + 1);

        eduLoan.checkDefault(1);

        EduLoan.Loan memory loan = eduLoan.getLoanDetails(1);
        assertEq(uint256(loan.status), uint256(EduLoan.LoanStatus.Defaulted));
    }

    function test_NotDefaultBeforeDeadline() public {
        _setupActiveLoan();

        vm.warp(block.timestamp + 100 days);
        eduLoan.checkDefault(1);

        EduLoan.Loan memory loan = eduLoan.getLoanDetails(1);
        assertEq(uint256(loan.status), uint256(EduLoan.LoanStatus.Active));
    }

    // ============================================
    // FUZZ TESTS
    // ============================================

    function testFuzz_ApplyLoan(uint256 amount) public {
        amount = bound(amount, 0.01 ether, 10 ether);

        vm.prank(alice);
        eduLoan.applyLoan(amount, "Test");

        EduLoan.Loan memory loan = eduLoan.getLoanDetails(1);
        assertEq(loan.principalAmount, amount);

        uint256 expectedInterest = (amount * 500) / 10000;
        assertEq(loan.totalAmount, amount + expectedInterest);
    }

    function testFuzz_MakePayment(uint256 paymentAmount) public {
        _setupActiveLoan();

        EduLoan.Loan memory loan = eduLoan.getLoanDetails(1);
        paymentAmount = bound(paymentAmount, 1, loan.totalAmount);

        vm.prank(alice);
        eduLoan.makePayment{value: paymentAmount}(1);

        EduLoan.Loan memory loanAfter = eduLoan.getLoanDetails(1);
        assertEq(loanAfter.amountRepaid, paymentAmount);
    }

    // ============================================
    // ============================================
    // VIEW FUNCTIONS TESTS
    // ============================================

    function test_CalculateInterest() public view {
        uint256 interest = eduLoan.calculateInterest(1 ether);
        assertEq(interest, 0.05 ether); // 5%
    }

    function test_GetRemainingAmount() public {
        _setupActiveLoan();

        EduLoan.Loan memory loan = eduLoan.getLoanDetails(1);
        assertEq(eduLoan.getRemainingAmount(1), loan.totalAmount);

        vm.prank(alice);
        eduLoan.makePayment{value: 0.5 ether}(1);

        assertEq(eduLoan.getRemainingAmount(1), loan.totalAmount - 0.5 ether);
    }

    function test_GetApprovalTime() public {
        vm.prank(alice);
        eduLoan.applyLoan(LOAN_AMOUNT, LOAN_PURPOSE);

        // Should revert - loan is still pending
        vm.expectRevert("Loan not yet approved!");
        eduLoan.getApprovalTime(1);

        // Approve the loan
        uint256 approvalBlockTime = block.timestamp;
        eduLoan.approveLoan(1);

        // Should now return valid timestamp
        uint256 approvalTime = eduLoan.getApprovalTime(1);
        assertEq(approvalTime, approvalBlockTime);
    }

    function test_GetDeadline() public {
        _setupActiveLoan();

        // Should return valid deadline after disbursement
        uint256 deadline = eduLoan.getDeadline(1);
        assertEq(deadline, block.timestamp + 365 days);
    }

    function test_RevertWhen_GetDeadlineNotDisbursed() public {
        vm.prank(alice);
        eduLoan.applyLoan(LOAN_AMOUNT, LOAN_PURPOSE);
        eduLoan.approveLoan(1);

        // Should revert - loan not yet disbursed (still in Approved status)
        vm.expectRevert("Loan not yet disbursed!");
        eduLoan.getDeadline(1);
    }

    function test_RevertWhen_GetDeadlinePending() public {
        vm.prank(alice);
        eduLoan.applyLoan(LOAN_AMOUNT, LOAN_PURPOSE);

        // Should revert - loan is in Pending status
        vm.expectRevert("Loan not yet disbursed!");
        eduLoan.getDeadline(1);
    }
}