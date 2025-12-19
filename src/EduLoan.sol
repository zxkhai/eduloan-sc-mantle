// SPDX-License-Identifier: MIT 
pragma solidity ^0.8.30;

contract EduLoan {
  enum LoanStatus { Pending, Approved, Active, Repaid, Defaulted, Rejected }

  struct Loan {
    uint256 loanId;
    uint256 principalAmount;
    uint256 totalAmount;
    uint256 amountRepaid;
    uint256 applicationTime;
    uint256 approvalTime;
    uint256 deadline;
    uint256 interestRate; // in basis points (e.g., 500 = 5%)
    address borrower;
    LoanStatus status;
    string purpose;
  }

  // State Variables
  address public admin;
  uint256 public loanCounter;

  uint256 public constant INTEREST_RATE = 500;
  uint256 public constant LOAN_DURATION = 365 days;
  uint256 public constant MIN_LOAN_AMOUNT = 0.01 ether;
  uint256 public constant MAX_LOAN_AMOUNT = 10 ether;

  mapping(uint256 => Loan) public loans;
  mapping(address => uint256[]) public borrowerLoans;

  // Events
  event LoanApplied(uint256 indexed loanId, address indexed borrower, uint256 amount, string purpose);
  event LoanApproved(uint256 indexed loanId, address indexed borrower, uint256 totalAmount);
  event LoanRejected(uint256 indexed loanId, address indexed borrower, string reason);
  event LoanDisbursed(uint256 indexed loanId, address indexed borrower, uint256 amount);
  event PaymentMade(uint256 indexed loanId, address indexed borrower, uint256 amount, uint256 remaining);
  event LoanRepaid(uint256 indexed loanId, address indexed borrower);
  event LoanDefaulted(uint256 indexed loanId, address indexed borrower);
  event FundsDeposited(address indexed sender, uint256 amount);
  event FundsWithdrawn(address indexed admin, uint256 amount);

  // Modifiers
  modifier onlyAdmin() {
    require(msg.sender == admin, "Hanya admin!");
    _;
  }

  modifier onlyBorrower(uint256 _loanId) {
    require(loans[_loanId].borrower == msg.sender, "Bukan borrower!");
    _;
  }

  modifier loanExists(uint256 _loanId) {
    require(_loanId > 0 && _loanId <= loanCounter, "Loan does not exist!");
    _;
  }

  modifier inStatus(uint256 _loanId, LoanStatus _status) {
    require(loans[_loanId].status == _status, "Invalid loan status!");
    _;
  }

  // Constructor
  constructor() {
    admin = msg.sender;
  }

  // Main Functions
  function applyLoan(uint256 _amount, string memory _purpose) public {
    require(_amount >= MIN_LOAN_AMOUNT, "Pinjaman terlalu kecil! Min 0.01 ETH");
    require(_amount <= MAX_LOAN_AMOUNT, "Pinjaman terlalu besar! Max 10 ETH");

    uint256 newLoanId = ++loanCounter;
    uint256 interest;
    unchecked {
      interest = (_amount * INTEREST_RATE) / 10000;
    }
    uint256 totalAmount = _amount + interest;

    Loan memory newLoan = Loan({
      loanId: newLoanId,
      principalAmount: _amount,
      totalAmount: totalAmount,
      amountRepaid: 0,
      applicationTime: block.timestamp,
      approvalTime: 0,
      deadline: 0,
      interestRate: INTEREST_RATE,
      borrower: msg.sender,
      status: LoanStatus.Pending,
      purpose: _purpose
    });

    loans[newLoanId] = newLoan;
    borrowerLoans[msg.sender].push(newLoanId);

    emit LoanApplied(newLoanId, msg.sender, _amount, _purpose);
  }

  function approveLoan(uint256 _loanId) public onlyAdmin loanExists(_loanId) inStatus(_loanId, LoanStatus.Pending) {
    Loan storage loan = loans[_loanId];
    loan.status = LoanStatus.Approved;
    loan.approvalTime = block.timestamp;

    emit LoanApproved(_loanId, loan.borrower, loan.totalAmount);
  }

  function rejectLoan(uint256 _loanId, string memory _reason) public onlyAdmin loanExists(_loanId) inStatus(_loanId, LoanStatus.Pending) {
    Loan storage loan = loans[_loanId];
    loan.status = LoanStatus.Rejected;

    emit LoanRejected(_loanId, loan.borrower, _reason);
  }

  function disburseLoan(uint256 _loanId) public onlyAdmin loanExists(_loanId) inStatus(_loanId, LoanStatus.Approved) {
    Loan storage loan = loans[_loanId];

    require(address(this).balance >= loan.principalAmount, "Saldo contract tidak cukup!");


    loan.deadline = block.timestamp + LOAN_DURATION;
    loan.status = LoanStatus.Active;

    (bool success, ) = loan.borrower.call{value: loan.principalAmount}("");
    require(success, "Transfer failed!");

    emit LoanDisbursed(_loanId, loan.borrower, loan.principalAmount);
  }

  function makePayment(uint256 _loanId) public payable onlyBorrower(_loanId) loanExists(_loanId) inStatus(_loanId, LoanStatus.Active) {
    require(msg.value > 0, "Payment must be greater than 0!");
    Loan storage loan = loans[_loanId];

    loan.amountRepaid += msg.value;

    uint256 remaining;
    unchecked {
      remaining = loan.amountRepaid < loan.totalAmount ? loan.totalAmount - loan.amountRepaid : 0;
    }

    if (loan.amountRepaid >= loan.totalAmount) {
      loan.status = LoanStatus.Repaid;
      emit LoanRepaid(_loanId, msg.sender);
    }

    emit PaymentMade(_loanId, msg.sender, msg.value, remaining);
  }

  function checkDefault(uint256 _loanId) public loanExists(_loanId) {
    Loan storage loan = loans[_loanId];

    require(loan.status == LoanStatus.Active, "Loan is not active!");
    if (block.timestamp > loan.deadline && loan.amountRepaid < loan.totalAmount) {
      loan.status = LoanStatus.Defaulted;
      emit LoanDefaulted(_loanId, loan.borrower);
    }
  }

  // View Function
  function getLoanDetails(uint256 _loanId) public view loanExists(_loanId) returns (Loan memory) {
    return loans[_loanId];
  }

  function calculateInterest(uint256 _principal) public pure returns (uint256) {
    return (_principal * INTEREST_RATE) / 10000;
  }

  function getMyLoans() public view returns (uint256[] memory) {
    return borrowerLoans[msg.sender];
  }

  function getRemainingAmount(uint256 _loanId) public view loanExists(_loanId) returns (uint256) {
    Loan memory loan = loans[_loanId];
    unchecked {
      return loan.amountRepaid >= loan.totalAmount ? 0 : loan.totalAmount - loan.amountRepaid;
    }
  }

  function getContractBalance() external view returns (uint256) {
    return address(this).balance;
  }

  function getTotalLoans() external view returns (uint256) {
    return loanCounter;
  }

  function getApprovalTime(uint256 _loanId) external view loanExists(_loanId) returns (uint256) {
    Loan memory loan = loans[_loanId];
    require(loan.status != LoanStatus.Pending, "Loan not yet approved!");
    return loan.approvalTime;
  }

  function getDeadline(uint256 _loanId) external view loanExists(_loanId) returns (uint256) {
    Loan memory loan = loans[_loanId];
    require(loan.status != LoanStatus.Pending && loan.status != LoanStatus.Approved, "Loan not yet disbursed!");
    return loan.deadline;
  }

  // Admin Functions
  function depositFunds() public payable onlyAdmin {
    require(msg.value > 0, "Deposit harus lebih dari 0!");
    emit FundsDeposited(msg.sender, msg.value);
  }

  function withdrawFunds(uint256 _amount) public onlyAdmin {
    require(_amount > 0 && _amount <= address(this).balance, "Saldo tidak cukup!");

    (bool success, ) = admin.call{value: _amount}("");
    require(success, "Withdrawal failed!");

    emit FundsWithdrawn(admin, _amount);
  }

  function transferAdmin(address _newAdmin) public onlyAdmin {
    require(_newAdmin != address(0), "Invalid address!");
    admin = _newAdmin;
  }

  receive() external payable {
    emit FundsDeposited(msg.sender, msg.value);
  }
}