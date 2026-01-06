;; Artist Cooperative DAO
;; A decentralized cooperative for artists to manage shared revenue and NFT royalties

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-invalid-proposal (err u103))
(define-constant err-proposal-expired (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-proposal-not-passed (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-no-claimable-amount (err u109))
(define-constant err-proposal-not-found (err u110))
(define-constant err-proposal-already-executed (err u111))
(define-constant err-voting-period-active (err u112))

;; Data Variables
(define-data-var treasury-balance uint u0)
(define-data-var total-members uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var distribution-counter uint u0)
(define-data-var minimum-quorum uint u50) ;; 50% quorum requirement
(define-data-var voting-period uint u1440) ;; blocks (~10 days)

;; Data Maps
(define-map members principal 
  {
    active: bool,
    contribution-total: uint,
    distributions-claimed: uint,
    joined-at: uint,
    reputation-score: uint
  }
)

(define-map member-contributions 
  { member: principal, contribution-id: uint }
  {
    amount: uint,
    timestamp: uint,
    source: (string-ascii 50)
  }
)

(define-map proposals uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposal-type: (string-ascii 20),
    amount: uint,
    recipient: (optional principal),
    created-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    passed: bool
  }
)

(define-map votes 
  { proposal-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

(define-map distributions uint
  {
    total-amount: uint,
    per-member-amount: uint,
    created-at: uint,
    distribution-type: (string-ascii 20),
    members-count: uint
  }
)

(define-map distribution-claims
  { distribution-id: uint, member: principal }
  { claimed: bool, amount: uint }
)

(define-map contribution-counter principal uint)

;; Private Functions

(define-private (is-member (account principal))
  (match (map-get? members account)
    member (get active member)
    false
  )
)

(define-private (get-member-count-active)
  (var-get total-members)
)

(define-private (calculate-quorum (votes-cast uint))
  (let 
    (
      (total (get-member-count-active))
      (required (/ (* total (var-get minimum-quorum)) u100))
    )
    (>= votes-cast required)
  )
)

(define-private (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-private (increment-member-contribution-counter (member principal))
  (let
    (
      (current (default-to u0 (map-get? contribution-counter member)))
    )
    (map-set contribution-counter member (+ current u1))
    (+ current u1)
  )
)

;; Read-Only Functions

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-member-info (member principal))
  (ok (map-get? members member))
)

(define-read-only (get-total-members)
  (ok (var-get total-members))
)

(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

(define-read-only (get-proposal-vote-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok {
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
      passed: (get passed proposal),
      executed: (get executed proposal)
    })
    err-proposal-not-found
  )
)

(define-read-only (get-member-vote (proposal-id uint) (member principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: member }))
)

(define-read-only (get-distribution (distribution-id uint))
  (ok (map-get? distributions distribution-id))
)

(define-read-only (get-distribution-claim-status (distribution-id uint) (member principal))
  (ok (map-get? distribution-claims { distribution-id: distribution-id, member: member }))
)

(define-read-only (is-active-member (account principal))
  (ok (is-member account))
)

;; Public Functions - Membership Management

(define-public (add-founding-member (new-member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (asserts! (not (is-member new-member)) err-already-member)
    (map-set members new-member {
      active: true,
      contribution-total: u0,
      distributions-claimed: u0,
      joined-at: stacks-block-height,
      reputation-score: u100
    })
    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

(define-public (add-member-via-proposal (new-member principal) (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )
    (asserts! (get executed proposal) err-proposal-not-passed)
    (asserts! (get passed proposal) err-proposal-not-passed)
    (asserts! (not (is-member new-member)) err-already-member)
    (map-set members new-member {
      active: true,
      contribution-total: u0,
      distributions-claimed: u0,
      joined-at: stacks-block-height,
      reputation-score: u50
    })
    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

;; Public Functions - Revenue Management

(define-public (contribute-revenue (amount uint) (source (string-ascii 50)))
  (let
    (
      (member-data (unwrap! (map-get? members tx-sender) err-not-member))
      (contrib-id (increment-member-contribution-counter tx-sender))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get active member-data) err-not-member)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set member-contributions 
      { member: tx-sender, contribution-id: contrib-id }
      {
        amount: amount,
        timestamp: stacks-block-height,
        source: source
      }
    )
    
    (map-set members tx-sender 
      (merge member-data { 
        contribution-total: (+ (get contribution-total member-data) amount),
        reputation-score: (+ (get reputation-score member-data) u1)
      })
    )
    
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

;; Public Functions - Proposal Management

(define-public (create-proposal 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (proposal-type (string-ascii 20))
  (amount uint)
  (recipient (optional principal))
)
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (member-data (unwrap! (map-get? members tx-sender) err-not-member))
    )
    (asserts! (get active member-data) err-not-member)
    
    (map-set proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      proposal-type: proposal-type,
      amount: amount,
      recipient: recipient,
      created-at: stacks-block-height,
      voting-ends-at: (+ stacks-block-height (var-get voting-period)),
      votes-for: u0,
      votes-against: u0,
      executed: false,
      passed: false
    })
    
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (member-data (unwrap! (map-get? members tx-sender) err-not-member))
    )
    (asserts! (get active member-data) err-not-member)
    (asserts! (not (has-voted proposal-id tx-sender)) err-already-voted)
    (asserts! (<= stacks-block-height (get voting-ends-at proposal)) err-proposal-expired)
    
    (map-set votes 
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-for, voted-at: stacks-block-height }
    )
    
    (map-set proposals proposal-id
      (merge proposal {
        votes-for: (if vote-for (+ (get votes-for proposal) u1) (get votes-for proposal)),
        votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) u1))
      })
    )
    
    (ok true)
  )
)

(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
    )
    (asserts! (> stacks-block-height (get voting-ends-at proposal)) err-voting-period-active)
    (asserts! (not (get executed proposal)) err-proposal-already-executed)
    
    (let
      (
        (quorum-met (calculate-quorum total-votes))
        (vote-passed (> (get votes-for proposal) (get votes-against proposal)))
        (proposal-passed (and quorum-met vote-passed))
      )
      (map-set proposals proposal-id
        (merge proposal {
          executed: true,
          passed: proposal-passed
        })
      )
      (ok proposal-passed)
    )
  )
)

(define-public (execute-payment-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (recipient (unwrap! (get recipient proposal) err-invalid-proposal))
    )
    (asserts! (get executed proposal) err-proposal-not-passed)
    (asserts! (get passed proposal) err-proposal-not-passed)
    (asserts! (>= (var-get treasury-balance) (get amount proposal)) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? (get amount proposal) tx-sender recipient)))
    (var-set treasury-balance (- (var-get treasury-balance) (get amount proposal)))
    (ok true)
  )
)

;; Public Functions - Distribution Management

(define-public (create-equal-distribution (total-amount uint))
  (let
    (
      (member-data (unwrap! (map-get? members tx-sender) err-not-member))
      (distribution-id (+ (var-get distribution-counter) u1))
      (member-count (var-get total-members))
      (per-member (/ total-amount member-count))
    )
    (asserts! (get active member-data) err-not-member)
    (asserts! (>= (var-get treasury-balance) total-amount) err-insufficient-funds)
    
    (map-set distributions distribution-id {
      total-amount: total-amount,
      per-member-amount: per-member,
      created-at: stacks-block-height,
      distribution-type: "equal",
      members-count: member-count
    })
    
    (var-set distribution-counter distribution-id)
    (ok distribution-id)
  )
)

(define-public (claim-distribution (distribution-id uint))
  (let
    (
      (distribution (unwrap! (map-get? distributions distribution-id) err-invalid-proposal))
      (member-data (unwrap! (map-get? members tx-sender) err-not-member))
      (claim-record (map-get? distribution-claims { distribution-id: distribution-id, member: tx-sender }))
    )
    (asserts! (get active member-data) err-not-member)
    (asserts! (is-none claim-record) err-already-voted)
    
    (let
      (
        (claim-amount (get per-member-amount distribution))
      )
      (asserts! (>= (var-get treasury-balance) claim-amount) err-insufficient-funds)
      
      (try! (as-contract (stx-transfer? claim-amount tx-sender tx-sender)))
      
      (map-set distribution-claims 
        { distribution-id: distribution-id, member: tx-sender }
        { claimed: true, amount: claim-amount }
      )
      
      (map-set members tx-sender
        (merge member-data {
          distributions-claimed: (+ (get distributions-claimed member-data) u1)
        })
      )
      
      (var-set treasury-balance (- (var-get treasury-balance) claim-amount))
      (ok claim-amount)
    )
  )
)

;; Public Functions - Governance Configuration

(define-public (update-quorum (new-quorum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (asserts! (<= new-quorum u100) err-invalid-amount)
    (asserts! (>= new-quorum u1) err-invalid-amount)
    (var-set minimum-quorum new-quorum)
    (ok true)
  )
)

(define-public (update-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (asserts! (>= new-period u144) err-invalid-amount) ;; minimum 1 day
    (var-set voting-period new-period)
    (ok true)
  )
)

