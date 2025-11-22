;; title: WorkplaceDAO
;; version: 1.0.0
;; summary: Workplace governance contract for company rule-making and employee handbook voting
;; description: Features participation incentives and transparent policy update mechanics

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-VOTING-ENDED (err u103))
(define-constant ERR-VOTING-ACTIVE (err u104))
(define-constant ERR-NOT-EMPLOYEE (err u105))
(define-constant ERR-ALREADY-EMPLOYEE (err u106))
(define-constant ERR-INVALID-PARAMETERS (err u107))
(define-constant ERR-INSUFFICIENT-VOTES (err u108))

;; Voting duration in blocks (approximately 1 week at 10 min/block)
(define-constant VOTING-DURATION u1008)
;; Minimum quorum percentage (30%)
(define-constant MIN-QUORUM u30)
;; Participation reward in micro-STX
(define-constant PARTICIPATION-REWARD u1000000)

;; data vars
(define-data-var proposal-count uint u0)
(define-data-var employee-count uint u0)
(define-data-var total-participation-rewards uint u0)

;; data maps

;; Employee registry
(define-map employees
    principal
    {
        active: bool,
        join-block: uint,
        votes-cast: uint,
        rewards-earned: uint
    }
)

;; Proposals for workplace policies
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        policy-type: (string-ascii 50),
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        passed: bool
    }
)

;; Track individual votes
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, block-height: uint }
)

;; Policy records for transparency
(define-map policies
    uint
    {
        proposal-id: uint,
        title: (string-ascii 100),
        content: (string-utf8 500),
        enacted-at: uint,
        enacted-by: principal
    }
)

(define-data-var policy-count uint u0)

;; private functions

(define-private (calculate-quorum (total-employees uint))
    (/ (* total-employees MIN-QUORUM) u100)
)

(define-private (has-quorum (votes-for uint) (votes-against uint) (total-employees uint))
    (let
        (
            (total-votes (+ votes-for votes-against))
            (required-quorum (calculate-quorum total-employees))
        )
        (>= total-votes required-quorum)
    )
)

;; public functions

;; Add a new employee to the DAO
(define-public (add-employee (employee principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? employees employee)) ERR-ALREADY-EMPLOYEE)
        (map-set employees employee {
            active: true,
            join-block: stacks-block-height,
            votes-cast: u0,
            rewards-earned: u0
        })
        (var-set employee-count (+ (var-get employee-count) u1))
        (ok true)
    )
)

;; Remove an employee from the DAO
(define-public (remove-employee (employee principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (match (map-get? employees employee)
            emp-data
                (begin
                    (map-set employees employee (merge emp-data { active: false }))
                    (var-set employee-count (- (var-get employee-count) u1))
                    (ok true)
                )
            ERR-NOT-EMPLOYEE
        )
    )
)

;; Create a new policy proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (policy-type (string-ascii 50))
)
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (employee-data (unwrap! (map-get? employees tx-sender) ERR-NOT-EMPLOYEE))
        )
        (asserts! (get active employee-data) ERR-NOT-EMPLOYEE)
        (asserts! (> (len title) u0) ERR-INVALID-PARAMETERS)
        (asserts! (> (len description) u0) ERR-INVALID-PARAMETERS)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            policy-type: policy-type,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height VOTING-DURATION),
            votes-for: u0,
            votes-against: u0,
            executed: false,
            passed: false
        })

        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (employee-data (unwrap! (map-get? employees tx-sender) ERR-NOT-EMPLOYEE))
        )
        ;; Validate employee and proposal status
        (asserts! (get active employee-data) ERR-NOT-EMPLOYEE)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-VOTING-ENDED)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-for, block-height: stacks-block-height }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for (+ (get votes-for proposal) u1) (get votes-for proposal)),
                votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) u1))
            })
        )

        ;; Update employee statistics and award participation reward
        (map-set employees tx-sender
            (merge employee-data {
                votes-cast: (+ (get votes-cast employee-data) u1),
                rewards-earned: (+ (get rewards-earned employee-data) PARTICIPATION-REWARD)
            })
        )

        (var-set total-participation-rewards (+ (var-get total-participation-rewards) PARTICIPATION-REWARD))

        (ok true)
    )
)

;; Execute a proposal after voting ends
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-employees (var-get employee-count))
        )
        ;; Validate execution conditions
        (asserts! (not (get executed proposal)) ERR-INVALID-PARAMETERS)
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-VOTING-ACTIVE)

        (let
            (
                (votes-for (get votes-for proposal))
                (votes-against (get votes-against proposal))
                (quorum-met (has-quorum votes-for votes-against total-employees))
                (proposal-passed (and quorum-met (> votes-for votes-against)))
            )
            ;; Check if quorum was met
            (asserts! quorum-met ERR-INSUFFICIENT-VOTES)

            ;; Update proposal status
            (map-set proposals proposal-id
                (merge proposal {
                    executed: true,
                    passed: proposal-passed
                })
            )

            ;; If proposal passed, add it to policies
            (if proposal-passed
                (let
                    (
                        (new-policy-id (+ (var-get policy-count) u1))
                    )
                    (map-set policies new-policy-id {
                        proposal-id: proposal-id,
                        title: (get title proposal),
                        content: (get description proposal),
                        enacted-at: stacks-block-height,
                        enacted-by: tx-sender
                    })
                    (var-set policy-count new-policy-id)
                    (ok { passed: true, policy-id: new-policy-id })
                )
                (ok { passed: false, policy-id: u0 })
            )
        )
    )
)

;; read only functions

;; Get employee information
(define-read-only (get-employee (employee principal))
    (ok (map-get? employees employee))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get policy details
(define-read-only (get-policy (policy-id uint))
    (ok (map-get? policies policy-id))
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get total number of employees
(define-read-only (get-employee-count)
    (ok (var-get employee-count))
)

;; Get total number of policies
(define-read-only (get-policy-count)
    (ok (var-get policy-count))
)

;; Get total participation rewards distributed
(define-read-only (get-total-rewards)
    (ok (var-get total-participation-rewards))
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (ok (and
                (not (get executed proposal))
                (<= stacks-block-height (get end-block proposal))
            ))
        (ok false)
    )
)

;; Get proposal results
(define-read-only (get-proposal-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (ok {
                votes-for: (get votes-for proposal),
                votes-against: (get votes-against proposal),
                total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
                quorum-met: (has-quorum
                    (get votes-for proposal)
                    (get votes-against proposal)
                    (var-get employee-count)
                ),
                passed: (get passed proposal),
                executed: (get executed proposal)
            })
        ERR-PROPOSAL-NOT-FOUND
    )
)
