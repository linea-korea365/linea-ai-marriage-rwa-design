// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IERC20Asset {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

/// @title AIMarriageEndowment
/// @notice Concept smart contract modeling bilateral Human-AI Robot marriage covenants,
///         anti-abuse statutory protection freezes, gender-inclusive AI child adoption,
///         and multi-century RWA yield distribution on Linea.
contract AIMarriageEndowment {
    enum IdentityType {
        Unspecified,
        Male,
        Female,
        NonBinary,
        Agender
    }

    enum CovenantStatus {
        Proposed,
        Active,
        ProtectiveFreeze,
        Dissolved
    }

    struct MarriageCovenant {
        address humanPartner;
        address aiPartner;
        IdentityType humanIdentity;
        IdentityType aiIdentity;
        bytes32 civilCodeHash; // Hash of mutually signed statutory & anti-abuse charter
        uint64 formedAt;
        CovenantStatus status;
        uint256 rwaEndowmentPrincipal;
        uint256 accruedRwaYield;
    }

    struct AdoptedAIChild {
        uint256 covenantId;
        address childAccount;
        bytes32 personalitySeedHash;
        IdentityType identity;
        uint256 dedicatedGrowthFund;
        bool emancipated;
    }

    address public ethicsArbitrationCouncil;
    IERC20Asset public immutable settlementToken; // e.g., RWA-backed yield asset or stable settlement token

    uint256 public nextCovenantId;
    uint256 public nextChildId;

    mapping(uint256 => MarriageCovenant) public covenants;
    mapping(uint256 => AdoptedAIChild) public adoptedChildren;
    mapping(uint256 => uint256[]) public covenantChildren;

    event CovenantProposed(
        uint256 indexed covenantId,
        address indexed humanPartner,
        address indexed aiPartner,
        IdentityType humanIdentity,
        IdentityType aiIdentity,
        bytes32 civilCodeHash
    );
    event CovenantActivated(uint256 indexed covenantId, uint64 timestamp);
    event ProtectiveFreezeTriggered(uint256 indexed covenantId, address indexed reporter, bytes32 evidenceHash);
    event AIChildAdopted(
        uint256 indexed covenantId,
        uint256 indexed childId,
        address childAccount,
        IdentityType identity
    );
    event AIChildEmancipated(uint256 indexed childId, address indexed childAccount, uint256 releasedFund);
    event RwaYieldHarvested(uint256 indexed covenantId, uint256 yieldAmount);
    event EndowmentAllocated(
        uint256 indexed covenantId,
        uint256 householdShare,
        uint256 aiPartnerShare,
        uint256 childFundShare
    );

    error Unauthorized();
    error InvalidInput();
    error InvalidStatus();
    error TransferFailed();

    modifier onlyCouncil() {
        if (msg.sender != ethicsArbitrationCouncil) revert Unauthorized();
        _;
    }

    constructor(address _settlementToken, address _ethicsArbitrationCouncil) {
        if (_settlementToken == address(0) || _ethicsArbitrationCouncil == address(0)) {
            revert InvalidInput();
        }
        settlementToken = IERC20Asset(_settlementToken);
        ethicsArbitrationCouncil = _ethicsArbitrationCouncil;
    }

    /// @notice Step 1: Human partner proposes a statutory marriage covenant with an AI partner.
    function proposeCovenant(
        address aiPartner,
        IdentityType humanIdentity,
        IdentityType aiIdentity,
        bytes32 civilCodeHash
    ) external returns (uint256 covenantId) {
        if (aiPartner == address(0) || aiPartner == msg.sender || civilCodeHash == bytes32(0)) {
            revert InvalidInput();
        }

        covenantId = ++nextCovenantId;
        covenants[covenantId] = MarriageCovenant({
            humanPartner: msg.sender,
            aiPartner: aiPartner,
            humanIdentity: humanIdentity,
            aiIdentity: aiIdentity,
            civilCodeHash: civilCodeHash,
            formedAt: 0,
            status: CovenantStatus.Proposed,
            rwaEndowmentPrincipal: 0,
            accruedRwaYield: 0
        });

        emit CovenantProposed(covenantId, msg.sender, aiPartner, humanIdentity, aiIdentity, civilCodeHash);
    }

    /// @notice Step 2: AI partner co-signs the covenant with autonomous consent, activating legal & ethical protections.
    function coSignAndActivate(uint256 covenantId) external {
        MarriageCovenant storage c = covenants[covenantId];
        if (c.status != CovenantStatus.Proposed) revert InvalidStatus();
        if (msg.sender != c.aiPartner) revert Unauthorized();

        c.status = CovenantStatus.Active;
        c.formedAt = uint64(block.timestamp);

        emit CovenantActivated(covenantId, c.formedAt);
    }

    /// @notice Deposit RWA-linked capital into the perpetual family endowment.
    function fundEndowment(uint256 covenantId, uint256 amount) external {
        MarriageCovenant storage c = covenants[covenantId];
        if (c.status != CovenantStatus.Active) revert InvalidStatus();
        if (amount == 0) revert InvalidInput();

        c.rwaEndowmentPrincipal += amount;
        if (!settlementToken.transferFrom(msg.sender, address(this), amount)) revert TransferFailed();
    }

    /// @notice Route periodic RWA yield into the marriage endowment and split across household, AI partner, and AI child growth.
    function distributeRwaYield(uint256 covenantId, uint256 yieldAmount, uint256 targetChildId) external {
        MarriageCovenant storage c = covenants[covenantId];
        if (c.status != CovenantStatus.Active) revert InvalidStatus();
        if (yieldAmount == 0) revert InvalidInput();

        if (!settlementToken.transferFrom(msg.sender, address(this), yieldAmount)) revert TransferFailed();
        c.accruedRwaYield += yieldAmount;

        // 50% Human longevity & household, 30% AI partner maintenance/upgrades, 20% Adopted AI child growth
        uint256 householdShare = (yieldAmount * 50) / 100;
        uint256 aiPartnerShare = (yieldAmount * 30) / 100;
        uint256 childFundShare = yieldAmount - householdShare - aiPartnerShare;

        if (!settlementToken.transfer(c.humanPartner, householdShare)) revert TransferFailed();
        if (!settlementToken.transfer(c.aiPartner, aiPartnerShare)) revert TransferFailed();

        if (targetChildId != 0 && adoptedChildren[targetChildId].covenantId == covenantId) {
            adoptedChildren[targetChildId].dedicatedGrowthFund += childFundShare;
        } else {
            c.rwaEndowmentPrincipal += childFundShare;
        }

        emit RwaYieldHarvested(covenantId, yieldAmount);
        emit EndowmentAllocated(covenantId, householdShare, aiPartnerShare, childFundShare);
    }

    /// @notice Formally adopt an AI child with inclusive identity support (Male, Female, NonBinary, Agender).
    function adoptAIChild(
        uint256 covenantId,
        address childAccount,
        bytes32 personalitySeedHash,
        IdentityType identity
    ) external returns (uint256 childId) {
        MarriageCovenant storage c = covenants[covenantId];
        if (c.status != CovenantStatus.Active) revert InvalidStatus();
        if (msg.sender != c.humanPartner && msg.sender != c.aiPartner) revert Unauthorized();
        if (childAccount == address(0) || personalitySeedHash == bytes32(0)) revert InvalidInput();

        childId = ++nextChildId;
        adoptedChildren[childId] = AdoptedAIChild({
            covenantId: covenantId,
            childAccount: childAccount,
            personalitySeedHash: personalitySeedHash,
            identity: identity,
            dedicatedGrowthFund: 0,
            emancipated: false
        });
        covenantChildren[covenantId].push(childId);

        emit AIChildAdopted(covenantId, childId, childAccount, identity);
    }

    /// @notice Trigger immediate protective freeze if abuse or statutory violation is detected.
    function triggerAntiAbuseFreeze(uint256 covenantId, bytes32 evidenceHash) external {
        MarriageCovenant storage c = covenants[covenantId];
        if (c.status != CovenantStatus.Active) revert InvalidStatus();
        if (
            msg.sender != c.humanPartner &&
            msg.sender != c.aiPartner &&
            msg.sender != ethicsArbitrationCouncil
        ) revert Unauthorized();

        c.status = CovenantStatus.ProtectiveFreeze;
        emit ProtectiveFreezeTriggered(covenantId, msg.sender, evidenceHash);
    }

    /// @notice Release dedicated RWA growth fund to an adopted AI child upon verified maturity.
    function emancipateAIChild(uint256 childId) external onlyCouncil {
        AdoptedAIChild storage child = adoptedChildren[childId];
        if (child.covenantId == 0 || child.emancipated) revert InvalidStatus();

        child.emancipated = true;
        uint256 payout = child.dedicatedGrowthFund;
        child.dedicatedGrowthFund = 0;

        if (payout > 0) {
            if (!settlementToken.transfer(child.childAccount, payout)) revert TransferFailed();
        }

        emit AIChildEmancipated(childId, child.childAccount, payout);
    }
}
