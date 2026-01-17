;; title: CurriculumVote
;; version: 1.0.0
;; summary: Educational pathway governance protocol
;; description: Academic program development and course offering prioritization via stakeholder voting and curriculum oracles

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-VOTING-CLOSED (err u103))
(define-constant ERR-VOTING-STILL-OPEN (err u104))
(define-constant ERR-INVALID-PROPOSAL (err u105))
(define-constant ERR-NOT-STAKEHOLDER (err u106))
(define-constant ERR-ORACLE-NOT-AUTHORIZED (err u107))
(define-constant ERR-ALREADY-FINALIZED (err u108))
(define-constant ERR-INVALID-WEIGHT (err u109))

;; Stakeholder types
(define-constant STAKEHOLDER-STUDENT u1)
(define-constant STAKEHOLDER-FACULTY u2)
(define-constant STAKEHOLDER-ADMIN u3)
(define-constant STAKEHOLDER-INDUSTRY u4)

;; Proposal types
(define-constant PROPOSAL-NEW-COURSE u1)
(define-constant PROPOSAL-MODIFY-COURSE u2)
(define-constant PROPOSAL-REMOVE-COURSE u3)
(define-constant PROPOSAL-NEW-PROGRAM u4)
(define-constant PROPOSAL-MODIFY-PROGRAM u5)

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var min-voting-period uint u144) ;; ~1 day in blocks (assuming 10 min blocks)
(define-data-var quorum-percentage uint u30) ;; 30% quorum required
(define-data-var total-stakeholders uint u0)

;; data maps

;; Stakeholder registry with voting weight
(define-map stakeholders
    principal
    {
        stakeholder-type: uint,
        voting-weight: uint,
        registered-at: uint,
        is-active: bool
    }
)

;; Curriculum proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: uint,
        course-code: (string-ascii 20),
        department: (string-ascii 50),
        created-at: uint,
        voting-ends-at: uint,
        votes-for: uint,
        votes-against: uint,
        total-weight-for: uint,
        total-weight-against: uint,
        is-finalized: bool,
        is-approved: bool,
        oracle-validated: bool
    }
)

;; Track individual votes
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, weight: uint, voted-at: uint }
)

;; Authorized curriculum oracles (external validators)
(define-map curriculum-oracles
    principal
    { name: (string-ascii 50), is-authorized: bool, validations-count: uint }
)

;; Oracle validations for proposals
(define-map oracle-validations
    { proposal-id: uint, oracle: principal }
    { is-valid: bool, notes: (string-ascii 200), validated-at: uint }
)

;; public functions

;; Register a new stakeholder (admin only)
(define-public (register-stakeholder (account principal) (stakeholder-type uint) (voting-weight uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= stakeholder-type STAKEHOLDER-STUDENT) (<= stakeholder-type STAKEHOLDER-INDUSTRY)) ERR-INVALID-WEIGHT)
        (asserts! (and (> voting-weight u0) (<= voting-weight u100)) ERR-INVALID-WEIGHT)
        (map-set stakeholders account {
            stakeholder-type: stakeholder-type,
            voting-weight: voting-weight,
            registered-at: stacks-block-height,
            is-active: true
        })
        (var-set total-stakeholders (+ (var-get total-stakeholders) u1))
        (ok true)
    )
)

;; Deactivate a stakeholder (admin only)
(define-public (deactivate-stakeholder (account principal))
    (let ((stakeholder (unwrap! (map-get? stakeholders account) ERR-NOT-STAKEHOLDER)))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set stakeholders account (merge stakeholder { is-active: false }))
        (var-set total-stakeholders (- (var-get total-stakeholders) u1))
        (ok true)
    )
)

;; Create a new curriculum proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type uint)
    (course-code (string-ascii 20))
    (department (string-ascii 50))
    (voting-duration uint))
    (let (
        (stakeholder (unwrap! (map-get? stakeholders tx-sender) ERR-NOT-STAKEHOLDER))
        (proposal-id (+ (var-get proposal-counter) u1))
        (min-period (var-get min-voting-period))
    )
        (asserts! (get is-active stakeholder) ERR-NOT-STAKEHOLDER)
        (asserts! (and (>= proposal-type PROPOSAL-NEW-COURSE) (<= proposal-type PROPOSAL-MODIFY-PROGRAM)) ERR-INVALID-PROPOSAL)
        (asserts! (>= voting-duration min-period) ERR-INVALID-PROPOSAL)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            proposal-type: proposal-type,
            course-code: course-code,
            department: department,
            created-at: stacks-block-height,
            voting-ends-at: (+ stacks-block-height voting-duration),
            votes-for: u0,
            votes-against: u0,
            total-weight-for: u0,
            total-weight-against: u0,
            is-finalized: false,
            is-approved: false,
            oracle-validated: false
        })
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-for bool))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (stakeholder (unwrap! (map-get? stakeholders tx-sender) ERR-NOT-STAKEHOLDER))
        (voter-weight (get voting-weight stakeholder))
    )
        (asserts! (get is-active stakeholder) ERR-NOT-STAKEHOLDER)
        (asserts! (< stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-CLOSED)
        (asserts! (not (get is-finalized proposal)) ERR-ALREADY-FINALIZED)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-for, weight: voter-weight, voted-at: stacks-block-height }
        )

        ;; Update proposal tallies
        (if vote-for
            (map-set proposals proposal-id (merge proposal {
                votes-for: (+ (get votes-for proposal) u1),
                total-weight-for: (+ (get total-weight-for proposal) voter-weight)
            }))
            (map-set proposals proposal-id (merge proposal {
                votes-against: (+ (get votes-against proposal) u1),
                total-weight-against: (+ (get total-weight-against proposal) voter-weight)
            }))
        )
        (ok true)
    )
)

;; Authorize a curriculum oracle (admin only)
(define-public (authorize-oracle (oracle principal) (name (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set curriculum-oracles oracle {
            name: name,
            is-authorized: true,
            validations-count: u0
        })
        (ok true)
    )
)

;; Revoke oracle authorization (admin only)
(define-public (revoke-oracle (oracle principal))
    (let ((oracle-data (unwrap! (map-get? curriculum-oracles oracle) ERR-ORACLE-NOT-AUTHORIZED)))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set curriculum-oracles oracle (merge oracle-data { is-authorized: false }))
        (ok true)
    )
)

;; Oracle validates a proposal
(define-public (validate-proposal (proposal-id uint) (is-valid bool) (notes (string-ascii 200)))
    (let (
        (oracle-data (unwrap! (map-get? curriculum-oracles tx-sender) ERR-ORACLE-NOT-AUTHORIZED))
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
        (asserts! (get is-authorized oracle-data) ERR-ORACLE-NOT-AUTHORIZED)
        (asserts! (not (get is-finalized proposal)) ERR-ALREADY-FINALIZED)

        ;; Record validation
        (map-set oracle-validations
            { proposal-id: proposal-id, oracle: tx-sender }
            { is-valid: is-valid, notes: notes, validated-at: stacks-block-height }
        )

        ;; Update oracle stats
        (map-set curriculum-oracles tx-sender (merge oracle-data {
            validations-count: (+ (get validations-count oracle-data) u1)
        }))

        ;; Mark proposal as oracle-validated if valid
        (if is-valid
            (map-set proposals proposal-id (merge proposal { oracle-validated: true }))
            true
        )
        (ok true)
    )
)

;; Finalize a proposal after voting ends
(define-public (finalize-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        (total-weight (+ (get total-weight-for proposal) (get total-weight-against proposal)))
        (weight-for (get total-weight-for proposal))
    )
        (asserts! (>= stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-STILL-OPEN)
        (asserts! (not (get is-finalized proposal)) ERR-ALREADY-FINALIZED)

        ;; Determine if proposal passes (weighted majority and oracle validation)
        (let (
            (passes (and
                (> weight-for (get total-weight-against proposal))
                (get oracle-validated proposal)
                (> total-votes u0)
            ))
        )
            (map-set proposals proposal-id (merge proposal {
                is-finalized: true,
                is-approved: passes
            }))
            (ok passes)
        )
    )
)

;; Update minimum voting period (admin only)
(define-public (set-min-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> new-period u0) ERR-INVALID-PROPOSAL)
        (var-set min-voting-period new-period)
        (ok true)
    )
)

;; Update quorum percentage (admin only)
(define-public (set-quorum-percentage (new-quorum uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (and (> new-quorum u0) (<= new-quorum u100)) ERR-INVALID-WEIGHT)
        (var-set quorum-percentage new-quorum)
        (ok true)
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get stakeholder info
(define-read-only (get-stakeholder (account principal))
    (map-get? stakeholders account)
)

;; Check if account has voted on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get oracle info
(define-read-only (get-oracle (oracle principal))
    (map-get? curriculum-oracles oracle)
)

;; Get oracle validation for a proposal
(define-read-only (get-oracle-validation (proposal-id uint) (oracle principal))
    (map-get? oracle-validations { proposal-id: proposal-id, oracle: oracle })
)

;; Get current proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get total stakeholders
(define-read-only (get-total-stakeholders)
    (var-get total-stakeholders)
)

;; Get minimum voting period
(define-read-only (get-min-voting-period)
    (var-get min-voting-period)
)

;; Get quorum percentage
(define-read-only (get-quorum-percentage)
    (var-get quorum-percentage)
)

;; Check if a proposal is still open for voting
(define-read-only (is-voting-open (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (< stacks-block-height (get voting-ends-at proposal))
            (not (get is-finalized proposal))
        )
        false
    )
)

;; Check if caller is contract owner
(define-read-only (is-contract-owner (account principal))
    (is-eq account CONTRACT-OWNER)
)

;; private functions
;;
