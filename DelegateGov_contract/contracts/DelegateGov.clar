;; title: DelegateGov
;; version: 1.0.0
;; summary: Proxy voting solution enabling remote shareholder participation
;; description: Corporate governance system with tokenized voting rights and delegated voting mechanisms

;; traits
;;

;; token definitions
;; Fungible token representing voting shares
(define-fungible-token voting-shares)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-proposal (err u102))
(define-constant err-proposal-expired (err u103))
(define-constant err-proposal-not-active (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-insufficient-shares (err u106))
(define-constant err-invalid-delegation (err u107))
(define-constant err-proposal-ended (err u108))
(define-constant err-invalid-amount (err u109))

;; data vars
;;
(define-data-var proposal-nonce uint u0)
(define-data-var total-shares-issued uint u0)

;; data maps
;;

;; Proposal structure
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 256),
        description: (string-ascii 1024),
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        active: bool
    }
)

;; Track who voted on which proposal
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, shares: uint }
)

;; Delegation mapping - who delegates to whom
(define-map delegations
    principal
    { delegate: principal, active: bool }
)

;; Track voting power (including delegated shares)
(define-map effective-voting-power
    { proposal-id: uint, voter: principal }
    uint
)

;; public functions
;;

;; Initialize the contract and mint initial shares to the owner
(define-public (initialize (initial-shares uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> initial-shares u0) err-invalid-amount)
        (try! (ft-mint? voting-shares initial-shares contract-owner))
        (var-set total-shares-issued initial-shares)
        (ok true)
    )
)

;; Issue new voting shares to a shareholder
(define-public (issue-shares (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (try! (ft-mint? voting-shares amount recipient))
        (var-set total-shares-issued (+ (var-get total-shares-issued) amount))
        (ok true)
    )
)

;; Transfer voting shares
(define-public (transfer-shares (amount uint) (recipient principal))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (ft-transfer? voting-shares amount tx-sender recipient)
    )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 256)) (description (string-ascii 1024)) (voting-period uint))
    (let
        (
            (proposal-id (+ (var-get proposal-nonce) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height voting-period))
        )
        (asserts! (> (ft-get-balance voting-shares tx-sender) u0) err-insufficient-shares)
        (asserts! (> voting-period u0) err-invalid-proposal)
        (map-set proposals
            proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                votes-for: u0,
                votes-against: u0,
                start-block: start-block,
                end-block: end-block,
                executed: false,
                active: true
            }
        )
        (var-set proposal-nonce proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
            (voter-shares (ft-get-balance voting-shares tx-sender))
            (delegation (map-get? delegations tx-sender))
        )
        ;; Verify proposal is active and within voting period
        (asserts! (get active proposal) err-proposal-not-active)
        (asserts! (>= stacks-block-height (get start-block proposal)) err-proposal-not-active)
        (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)

        ;; Check if already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)

        ;; Check if voting rights are delegated
        (asserts!
            (or
                (is-none delegation)
                (not (get active (unwrap! delegation err-invalid-delegation)))
            )
            err-not-authorized
        )

        ;; Require voter to have shares
        (asserts! (> voter-shares u0) err-insufficient-shares)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-for, shares: voter-shares }
        )

        ;; Update proposal vote counts
        (map-set proposals
            proposal-id
            (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) voter-shares)
                    (get votes-for proposal)
                ),
                votes-against: (if vote-for
                    (get votes-against proposal)
                    (+ (get votes-against proposal) voter-shares)
                )
            })
        )
        (ok true)
    )
)

;; Delegate voting rights to another address
(define-public (delegate-voting-rights (delegate principal))
    (begin
        (asserts! (not (is-eq tx-sender delegate)) err-invalid-delegation)
        (asserts! (> (ft-get-balance voting-shares tx-sender) u0) err-insufficient-shares)
        (ok (map-set delegations
            tx-sender
            { delegate: delegate, active: true }
        ))
    )
)

;; Revoke delegation
(define-public (revoke-delegation)
    (let
        (
            (delegation (unwrap! (map-get? delegations tx-sender) err-invalid-delegation))
        )
        (ok (map-set delegations
            tx-sender
            { delegate: (get delegate delegation), active: false }
        ))
    )
)

;; Vote on behalf of delegators
(define-public (vote-as-delegate (proposal-id uint) (vote-for bool) (delegator principal))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
            (delegation (unwrap! (map-get? delegations delegator) err-invalid-delegation))
            (delegator-shares (ft-get-balance voting-shares delegator))
        )
        ;; Verify caller is the delegate
        (asserts! (is-eq tx-sender (get delegate delegation)) err-not-authorized)
        (asserts! (get active delegation) err-invalid-delegation)

        ;; Verify proposal is active
        (asserts! (get active proposal) err-proposal-not-active)
        (asserts! (>= stacks-block-height (get start-block proposal)) err-proposal-not-active)
        (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)

        ;; Check if delegator already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: delegator })) err-already-voted)

        ;; Require delegator to have shares
        (asserts! (> delegator-shares u0) err-insufficient-shares)

        ;; Record the vote on behalf of delegator
        (map-set votes
            { proposal-id: proposal-id, voter: delegator }
            { vote: vote-for, shares: delegator-shares }
        )

        ;; Update proposal vote counts
        (map-set proposals
            proposal-id
            (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) delegator-shares)
                    (get votes-for proposal)
                ),
                votes-against: (if vote-for
                    (get votes-against proposal)
                    (+ (get votes-against proposal) delegator-shares)
                )
            })
        )
        (ok true)
    )
)

;; Close a proposal (can only be done by proposer or owner after voting period)
(define-public (close-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
        )
        (asserts!
            (or
                (is-eq tx-sender (get proposer proposal))
                (is-eq tx-sender contract-owner)
            )
            err-not-authorized
        )
        (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-not-active)
        (ok (map-set proposals
            proposal-id
            (merge proposal { active: false, executed: true })
        ))
    )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get vote for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get voting share balance
(define-read-only (get-shares (account principal))
    (ok (ft-get-balance voting-shares account))
)

;; Get delegation info
(define-read-only (get-delegation (delegator principal))
    (ok (map-get? delegations delegator))
)

;; Get total shares issued
(define-read-only (get-total-shares)
    (ok (var-get total-shares-issued))
)

;; Get current proposal nonce
(define-read-only (get-proposal-count)
    (ok (var-get proposal-nonce))
)

;; Check if proposal passed (more votes for than against)
(define-read-only (proposal-passed (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
        )
        (ok (> (get votes-for proposal) (get votes-against proposal)))
    )
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
        )
        (ok {
            active: (get active proposal),
            ended: (> stacks-block-height (get end-block proposal)),
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            passed: (> (get votes-for proposal) (get votes-against proposal))
        })
    )
)

;; private functions
;;
