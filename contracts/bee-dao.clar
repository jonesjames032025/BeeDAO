;; BeeDAO - Decentralized Beekeeping DAO Smart Contract
;; A comprehensive system for tracking honey production and rewarding beekeepers

;; ==================================================
;; CONSTANTS
;; ==================================================

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u1001))
(define-constant ERR-ALREADY-REGISTERED (err u1002))
(define-constant ERR-NOT-REGISTERED (err u1003))
(define-constant ERR-INVALID-AMOUNT (err u1004))
(define-constant ERR-INVALID-GRADE (err u1005))
(define-constant ERR-TOO-FREQUENT (err u1006))
(define-constant ERR-NO-REWARDS (err u1007))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u1008))
(define-constant ERR-ALREADY-VOTED (err u1009))
(define-constant ERR-VOTING-ENDED (err u1010))
(define-constant ERR-INSUFFICIENT-BALANCE (err u1011))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant BASE-REWARD-RATE u10) ;; 10 tokens per kg
(define-constant QUALITY-MULTIPLIER u120) ;; 1.2x for premium grade (expressed as 120/100)
(define-constant CONSISTENCY-BONUS u120) ;; 1.2x bonus (expressed as 120/100)
(define-constant EARLY-PRODUCER-BONUS u150) ;; 1.5x bonus for first 100 producers
(define-constant EARLY-PRODUCER-LIMIT u100)
(define-constant MIN-REPORT-INTERVAL u144) ;; ~1 day in blocks
(define-constant MAX-QUALITY-GRADE u3) ;; Quality grades: 1=standard, 2=premium, 3=organic
(define-constant TOTAL-TOKEN-SUPPLY u10000000) ;; 10M tokens
(define-constant PROPOSAL-VOTING-PERIOD u1008) ;; ~1 week in blocks
(define-constant MIN-VOTING-TOKENS u100)

;; ==================================================
;; DATA STRUCTURES
;; ==================================================

;; Producer information
(define-map producers principal {
    name: (string-ascii 50),
    location: (string-ascii 100),
    total-production: uint,
    last-report-block: uint,
    reward-balance: uint,
    verified: bool,
    registration-block: uint,
    consistency-streak: uint,
    total-reports: uint
})

;; Production reports
(define-map production-reports { producer: principal, report-id: uint } {
    quantity: uint, ;; in grams
    quality-grade: uint,
    timestamp: uint,
    block-height: uint,
    reward-earned: uint
})

;; Token balances
(define-map token-balances principal uint)

;; Governance proposals
(define-map proposals uint {
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    votes-for: uint,
    votes-against: uint,
    voting-end-block: uint,
    executed: bool,
    created-at: uint
})

;; Voting records
(define-map votes { proposal-id: uint, voter: principal } {
    vote: bool, ;; true = for, false = against
    weight: uint,
    block-height: uint
})

;; ==================================================
;; DATA VARIABLES
;; ==================================================

(define-data-var total-producers uint u0)
(define-data-var total-production uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var next-report-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var contract-balance uint TOTAL-TOKEN-SUPPLY)

;; ==================================================
;; PRIVATE FUNCTIONS
;; ==================================================

;; Calculate reward for production report
(define-private (calculate-reward (quantity uint) (quality-grade uint) (producer-data {name: (string-ascii 50), location: (string-ascii 100), total-production: uint, last-report-block: uint, reward-balance: uint, verified: bool, registration-block: uint, consistency-streak: uint, total-reports: uint}))
    (let
        (
            (base-reward (* quantity BASE-REWARD-RATE))
            (quality-bonus (if (> quality-grade u1) 
                             (/ (* base-reward QUALITY-MULTIPLIER) u100)
                             base-reward))
            (consistency-bonus (if (> (get consistency-streak producer-data) u5)
                                 (/ (* quality-bonus CONSISTENCY-BONUS) u100)
                                 quality-bonus))
            (early-bonus (if (< (var-get total-producers) EARLY-PRODUCER-LIMIT)
                           (/ (* consistency-bonus EARLY-PRODUCER-BONUS) u100)
                           consistency-bonus))
        )
        early-bonus
    )
)

;; Check if producer can report (not too frequent)
(define-private (can-report (producer principal))
    (match (map-get? producers producer)
        producer-data (> (- burn-block-height (get last-report-block producer-data)) MIN-REPORT-INTERVAL)
        false
    )
)

;; Update consistency streak
(define-private (update-consistency-streak (producer principal) (current-block uint))
    (match (map-get? producers producer)
        producer-data
        (let
            (
                (last-report (get last-report-block producer-data))
                (block-diff (- current-block last-report))
                (current-streak (get consistency-streak producer-data))
            )
            (if (and (> block-diff MIN-REPORT-INTERVAL) (< block-diff (* MIN-REPORT-INTERVAL u7))) ;; Within a week
                (+ current-streak u1)
                u1 ;; Reset streak
            )
        )
        u1
    )
)

;; Transfer tokens internal function
(define-private (transfer-tokens (from principal) (to principal) (amount uint))
    (let
        (
            (from-balance (default-to u0 (map-get? token-balances from)))
            (to-balance (default-to u0 (map-get? token-balances to)))
        )
        (if (>= from-balance amount)
            (begin
                (map-set token-balances from (- from-balance amount))
                (map-set token-balances to (+ to-balance amount))
                (ok true)
            )
            ERR-INSUFFICIENT-BALANCE
        )
    )
)

;; ==================================================
;; PUBLIC FUNCTIONS
;; ==================================================

;; Register as a honey producer
(define-public (register-producer (name (string-ascii 50)) (location (string-ascii 100)))
    (let
        (
            (producer tx-sender)
            (current-producers (var-get total-producers))
        )
        (asserts! (is-none (map-get? producers producer)) ERR-ALREADY-REGISTERED)
        (asserts! (> (len name) u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len location) u0) ERR-INVALID-AMOUNT)
        
        ;; Register producer
        (map-set producers producer {
            name: name,
            location: location,
            total-production: u0,
            last-report-block: u0,
            reward-balance: u0,
            verified: false,
            registration-block: burn-block-height,
            consistency-streak: u0,
            total-reports: u0
        })
        
        ;; Initialize token balance with welcome bonus
        (map-set token-balances producer u100)
        
        ;; Update total producers
        (var-set total-producers (+ current-producers u1))
        
        (ok {
            producer: producer,
            total-producers: (+ current-producers u1),
            welcome-bonus: u100
        })
    )
)

;; Report honey production
(define-public (report-production (quantity uint) (quality-grade uint))
    (let
        (
            (producer tx-sender)
            (report-id (var-get next-report-id))
            (current-block burn-block-height)
        )
        (asserts! (is-some (map-get? producers producer)) ERR-NOT-REGISTERED)
        (asserts! (> quantity u0) ERR-INVALID-AMOUNT)
        (asserts! (and (> quality-grade u0) (<= quality-grade MAX-QUALITY-GRADE)) ERR-INVALID-GRADE)
        (asserts! (can-report producer) ERR-TOO-FREQUENT)
        
        (match (map-get? producers producer)
            producer-data
            (let
                (
                    (reward-amount (calculate-reward quantity quality-grade producer-data))
                    (new-streak (update-consistency-streak producer current-block))
                    (new-total-production (+ (get total-production producer-data) quantity))
                    (new-total-reports (+ (get total-reports producer-data) u1))
                    (new-reward-balance (+ (get reward-balance producer-data) reward-amount))
                )
                
                ;; Update producer data
                (map-set producers producer (merge producer-data {
                    total-production: new-total-production,
                    last-report-block: current-block,
                    reward-balance: new-reward-balance,
                    consistency-streak: new-streak,
                    total-reports: new-total-reports
                }))
                
                ;; Store production report
                (map-set production-reports { producer: producer, report-id: report-id } {
                    quantity: quantity,
                    quality-grade: quality-grade,
                    timestamp: (unwrap-panic (get-stacks-block-info? time current-block)),
                    block-height: current-block,
                    reward-earned: reward-amount
                })
                
                ;; Update global stats
                (var-set total-production (+ (var-get total-production) quantity))
                (var-set next-report-id (+ report-id u1))
                
                (ok {
                    report-id: report-id,
                    quantity: quantity,
                    quality-grade: quality-grade,
                    reward-earned: reward-amount,
                    consistency-streak: new-streak
                })
            )
            ERR-NOT-REGISTERED
        )
    )
)

;; Claim accumulated rewards
(define-public (claim-rewards)
    (let
        (
            (producer tx-sender)
        )
        (asserts! (is-some (map-get? producers producer)) ERR-NOT-REGISTERED)
        
        (match (map-get? producers producer)
            producer-data
            (let
                (
                    (reward-amount (get reward-balance producer-data))
                )
                (asserts! (> reward-amount u0) ERR-NO-REWARDS)
                
                ;; Transfer rewards from contract to producer
                (try! (transfer-tokens (as-contract tx-sender) producer reward-amount))
                
                ;; Reset reward balance
                (map-set producers producer (merge producer-data {
                    reward-balance: u0
                }))
                
                ;; Update global stats
                (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward-amount))
                
                (ok {
                    producer: producer,
                    rewards-claimed: reward-amount
                })
            )
            ERR-NOT-REGISTERED
        )
    )
)

;; Create governance proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)))
    (let
        (
            (proposer tx-sender)
            (proposal-id (var-get next-proposal-id))
            (proposer-balance (default-to u0 (map-get? token-balances proposer)))
        )
        (asserts! (>= proposer-balance MIN-VOTING-TOKENS) ERR-INSUFFICIENT-BALANCE)
        (asserts! (> (len title) u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len description) u0) ERR-INVALID-AMOUNT)
        
        ;; Create proposal
        (map-set proposals proposal-id {
            title: title,
            description: description,
            proposer: proposer,
            votes-for: u0,
            votes-against: u0,
            voting-end-block: (+ burn-block-height PROPOSAL-VOTING-PERIOD),
            executed: false,
            created-at: burn-block-height
        })
        
        ;; Update next proposal ID
        (var-set next-proposal-id (+ proposal-id u1))
        
        (ok {
            proposal-id: proposal-id,
            proposer: proposer,
            voting-end-block: (+ burn-block-height PROPOSAL-VOTING-PERIOD)
        })
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
    (let
        (
            (voter tx-sender)
            (voter-balance (default-to u0 (map-get? token-balances voter)))
        )
        (asserts! (>= voter-balance MIN-VOTING-TOKENS) ERR-INSUFFICIENT-BALANCE)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: voter })) ERR-ALREADY-VOTED)
        
        (match (map-get? proposals proposal-id)
            proposal-data
            (begin
                (asserts! (<= burn-block-height (get voting-end-block proposal-data)) ERR-VOTING-ENDED)
                
                ;; Record vote
                (map-set votes { proposal-id: proposal-id, voter: voter } {
                    vote: vote,
                    weight: voter-balance,
                    block-height: burn-block-height
                })
                
                ;; Update proposal vote counts
                (map-set proposals proposal-id (merge proposal-data {
                    votes-for: (if vote (+ (get votes-for proposal-data) voter-balance) (get votes-for proposal-data)),
                    votes-against: (if vote (get votes-against proposal-data) (+ (get votes-against proposal-data) voter-balance))
                }))
                
                (ok {
                    proposal-id: proposal-id,
                    voter: voter,
                    vote: vote,
                    weight: voter-balance
                })
            )
            ERR-PROPOSAL-NOT-FOUND
        )
    )
)

;; ==================================================
;; READ-ONLY FUNCTIONS
;; ==================================================

;; Get producer information
(define-read-only (get-producer-info (producer principal))
    (map-get? producers producer)
)

;; Get token balance
(define-read-only (get-token-balance (account principal))
    (default-to u0 (map-get? token-balances account))
)

;; Get production report
(define-read-only (get-production-report (producer principal) (report-id uint))
    (map-get? production-reports { producer: producer, report-id: report-id })
)

;; Get proposal information
(define-read-only (get-proposal-info (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote information
(define-read-only (get-vote-info (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get global statistics
(define-read-only (get-global-stats)
    {
        total-producers: (var-get total-producers),
        total-production: (var-get total-production),
        total-rewards-distributed: (var-get total-rewards-distributed),
        contract-balance: (var-get contract-balance),
        next-report-id: (var-get next-report-id),
        next-proposal-id: (var-get next-proposal-id)
    }
)

;; Get reward rate information
(define-read-only (get-reward-rates)
    {
        base-rate: BASE-REWARD-RATE,
        quality-multiplier: QUALITY-MULTIPLIER,
        consistency-bonus: CONSISTENCY-BONUS,
        early-producer-bonus: EARLY-PRODUCER-BONUS,
        early-producer-limit: EARLY-PRODUCER-LIMIT
    }
)

;; Check if producer can report now
(define-read-only (can-producer-report (producer principal))
    (match (map-get? producers producer)
        producer-data (> (- burn-block-height (get last-report-block producer-data)) MIN-REPORT-INTERVAL)
        false
    )
)

;; Get top producers by total production
(define-read-only (get-producer-rank (producer principal))
    (match (map-get? producers producer)
        producer-data (get total-production producer-data)
        u0
    )
)

;; Calculate potential reward for a given production amount
(define-read-only (calculate-potential-reward (producer principal) (quantity uint) (quality-grade uint))
    (match (map-get? producers producer)
        producer-data (calculate-reward quantity quality-grade producer-data)
        u0
    )
)

;; ==================================================
;; ADMINISTRATIVE FUNCTIONS
;; ==================================================

;; Verify a producer (only contract owner)
(define-public (verify-producer (producer principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (asserts! (is-some (map-get? producers producer)) ERR-NOT-REGISTERED)
        
        (match (map-get? producers producer)
            producer-data
            (begin
                (map-set producers producer (merge producer-data { verified: true }))
                (ok { producer: producer, verified: true })
            )
            ERR-NOT-REGISTERED
        )
    )
)

;; Initialize contract with tokens (only called once)
(define-public (initialize-contract)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (map-set token-balances (as-contract tx-sender) TOTAL-TOKEN-SUPPLY)
        (ok { total-supply: TOTAL-TOKEN-SUPPLY })
    )
)

;; title: bee-dao
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

