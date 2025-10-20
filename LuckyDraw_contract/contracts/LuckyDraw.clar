;; title: LuckyDraw
;; version: 1.0.0
;; summary: A daily prize draw protocol with participation mining and loyalty rewards
;; description: Users can participate in daily draws, earn rewards through participation mining,
;;              and receive loyalty bonuses. The contract manages draw entries, random winner selection,
;;              and reward distribution.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-PARTICIPATED (err u101))
(define-constant ERR-DRAW-NOT-ACTIVE (err u102))
(define-constant ERR-NO-PARTICIPANTS (err u103))
(define-constant ERR-DRAW-NOT-ENDED (err u104))
(define-constant ERR-INVALID-AMOUNT (err u105))
(define-constant ERR-INSUFFICIENT-BALANCE (err u106))
(define-constant ERR-TRANSFER-FAILED (err u107))

;; Entry fee in microSTX (0.1 STX)
(define-constant ENTRY-FEE u100000)

;; Participation mining reward (0.05 STX)
(define-constant PARTICIPATION-REWARD u50000)

;; Loyalty bonus percentage (5% extra for participants with streak >= 5)
(define-constant LOYALTY-THRESHOLD u5)
(define-constant LOYALTY-BONUS-PCT u5)

;; Data Variables
(define-data-var current-draw-id uint u1)
(define-data-var total-participants uint u0)
(define-data-var prize-pool uint u0)

;; Data Maps

;; Draw information
(define-map draws
    uint
    {
        start-block: uint,
        end-block: uint,
        total-entries: uint,
        prize-amount: uint,
        winner: (optional principal),
        is-active: bool,
        is-finalized: bool
    }
)

;; Participant entries for each draw
(define-map draw-participants
    { draw-id: uint, participant: principal }
    {
        entry-block: uint,
        participation-count: uint,
        loyalty-streak: uint
    }
)

;; User statistics
(define-map user-stats
    principal
    {
        total-participations: uint,
        total-wins: uint,
        current-streak: uint,
        total-rewards-earned: uint
    }
)

;; List of participants per draw (for winner selection)
(define-map draw-participant-list
    { draw-id: uint, index: uint }
    principal
)

;; Read-only functions

;; Get current draw information
(define-read-only (get-current-draw)
    (let ((draw-id (var-get current-draw-id)))
        (map-get? draws draw-id)
    )
)

;; Get draw by ID
(define-read-only (get-draw (draw-id uint))
    (map-get? draws draw-id)
)

;; Get user participation for a draw
(define-read-only (get-participation (draw-id uint) (participant principal))
    (map-get? draw-participants { draw-id: draw-id, participant: participant })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
    (default-to
        { total-participations: u0, total-wins: u0, current-streak: u0, total-rewards-earned: u0 }
        (map-get? user-stats user)
    )
)

;; Get current draw ID
(define-read-only (get-current-draw-id)
    (ok (var-get current-draw-id))
)

;; Get prize pool
(define-read-only (get-prize-pool)
    (ok (var-get prize-pool))
)

;; Check if user has participated in current draw
(define-read-only (has-participated (draw-id uint) (participant principal))
    (is-some (map-get? draw-participants { draw-id: draw-id, participant: participant }))
)

;; Calculate total reward for a user
(define-read-only (calculate-reward (user principal))
    (let
        (
            (stats (get-user-stats user))
            (streak (get current-streak stats))
            (base-reward PARTICIPATION-REWARD)
        )
        (if (>= streak LOYALTY-THRESHOLD)
            ;; Apply loyalty bonus
            (+ base-reward (/ (* base-reward LOYALTY-BONUS-PCT) u100))
            base-reward
        )
    )
)

;; Private functions

;; Update user statistics and return the reward amount
(define-private (update-user-stats (user principal) (is-win bool))
    (let
        (
            (current-stats (get-user-stats user))
            (new-participations (+ (get total-participations current-stats) u1))
            (new-wins (if is-win (+ (get total-wins current-stats) u1) (get total-wins current-stats)))
            (new-streak (+ (get current-streak current-stats) u1))
            (reward (calculate-reward user))
            (new-rewards (+ (get total-rewards-earned current-stats) reward))
        )
        (map-set user-stats user
            {
                total-participations: new-participations,
                total-wins: new-wins,
                current-streak: new-streak,
                total-rewards-earned: new-rewards
            }
        )
        reward
    )
)

;; Reset user streak
(define-private (reset-user-streak (user principal))
    (let
        (
            (current-stats (get-user-stats user))
        )
        (map-set user-stats user
            (merge current-stats { current-streak: u0 })
        )
        (ok true)
    )
)

;; Public functions

;; Initialize a new draw (only contract owner)
(define-public (start-new-draw (duration-blocks uint))
    (let
        (
            (draw-id (var-get current-draw-id))
            (start-block block-height)
            (end-block (+ block-height duration-blocks))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        (map-set draws draw-id
            {
                start-block: start-block,
                end-block: end-block,
                total-entries: u0,
                prize-amount: u0,
                winner: none,
                is-active: true,
                is-finalized: false
            }
        )
        (ok draw-id)
    )
)

;; Participate in the current draw
(define-public (participate)
    (let
        (
            (draw-id (var-get current-draw-id))
            (draw-info (unwrap! (map-get? draws draw-id) ERR-DRAW-NOT-ACTIVE))
            (participant tx-sender)
            (current-entries (get total-entries draw-info))
            (current-pool (var-get prize-pool))
        )
        ;; Validate draw is active
        (asserts! (get is-active draw-info) ERR-DRAW-NOT-ACTIVE)
        (asserts! (< block-height (get end-block draw-info)) ERR-DRAW-NOT-ACTIVE)

        ;; Check if user already participated
        (asserts! (not (has-participated draw-id participant)) ERR-ALREADY-PARTICIPATED)

        ;; Transfer entry fee to contract
        (try! (stx-transfer? ENTRY-FEE participant (as-contract tx-sender)))

        ;; Record participation
        (map-set draw-participants
            { draw-id: draw-id, participant: participant }
            {
                entry-block: block-height,
                participation-count: (+ (get total-participations (get-user-stats participant)) u1),
                loyalty-streak: (get current-streak (get-user-stats participant))
            }
        )

        ;; Add participant to list
        (map-set draw-participant-list
            { draw-id: draw-id, index: current-entries }
            participant
        )

        ;; Update draw info
        (map-set draws draw-id
            (merge draw-info
                {
                    total-entries: (+ current-entries u1),
                    prize-amount: (+ (get prize-amount draw-info) ENTRY-FEE)
                }
            )
        )

        ;; Update prize pool
        (var-set prize-pool (+ current-pool ENTRY-FEE))

        ;; Update user stats and get reward
        (let ((reward (update-user-stats participant false)))
            ;; Transfer participation mining reward
            (try! (as-contract (stx-transfer? reward tx-sender participant)))
            (ok { draw-id: draw-id, reward: reward })
        )
    )
)

;; Finalize draw and select winner (only contract owner)
(define-public (finalize-draw (draw-id uint))
    (let
        (
            (draw-info (unwrap! (map-get? draws draw-id) ERR-DRAW-NOT-ACTIVE))
            (total-entries (get total-entries draw-info))
        )
        ;; Validate
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active draw-info) ERR-DRAW-NOT-ACTIVE)
        (asserts! (>= block-height (get end-block draw-info)) ERR-DRAW-NOT-ENDED)
        (asserts! (> total-entries u0) ERR-NO-PARTICIPANTS)

        ;; Select winner using pseudo-random selection
        (let
            (
                (vrf-seed-buff (unwrap-panic (get-block-info? vrf-seed block-height)))
                ;; Take first 16 bytes of the 32-byte VRF seed for buff-to-uint-be
                (vrf-seed-16 (unwrap-panic (as-max-len? vrf-seed-buff u16)))
                (random-seed (buff-to-uint-be vrf-seed-16))
                (winner-index (mod (+ random-seed draw-id) total-entries))
                (winner (unwrap! (map-get? draw-participant-list { draw-id: draw-id, index: winner-index }) ERR-NO-PARTICIPANTS))
                (prize (get prize-amount draw-info))
            )
            ;; Update draw with winner
            (map-set draws draw-id
                (merge draw-info
                    {
                        winner: (some winner),
                        is-active: false,
                        is-finalized: true
                    }
                )
            )

            ;; Update winner stats
            (update-user-stats winner true)

            ;; Transfer prize to winner
            (try! (as-contract (stx-transfer? prize tx-sender winner)))

            ;; Update prize pool
            (var-set prize-pool (- (var-get prize-pool) prize))

            ;; Increment draw ID for next draw
            (var-set current-draw-id (+ draw-id u1))

            (ok { winner: winner, prize: prize })
        )
    )
)

;; Emergency function to deactivate a draw (only contract owner)
(define-public (deactivate-draw (draw-id uint))
    (let
        (
            (draw-info (unwrap! (map-get? draws draw-id) ERR-DRAW-NOT-ACTIVE))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        (map-set draws draw-id
            (merge draw-info { is-active: false })
        )
        (ok true)
    )
)

;; Initialize the first draw on contract deployment
(begin
    (map-set draws u1
        {
            start-block: block-height,
            end-block: (+ block-height u144), ;; Approximately 24 hours (144 blocks)
            total-entries: u0,
            prize-amount: u0,
            winner: none,
            is-active: true,
            is-finalized: false
        }
    )
)
