;; HealthChain - Decentralized Wellness Rewards Protocol

(define-trait wellness-certificate
  ((transfer (uint principal principal) (response bool uint))
   (get-owner (uint) (response (optional principal) uint))
   (get-last-token-id () (response uint uint))
   (get-token-uri (uint) (response (optional (string-utf8 256)) uint))))

(define-constant ERR-NOT-OPERATOR (err u500))
(define-constant ERR-ACTIVITY-MINIMAL (err u501))
(define-constant ERR-INVALID-PARTICIPANT (err u502))
(define-constant ERR-WELLNESS-GRANTED (err u503))
(define-constant ERR-NETWORK-OFFLINE (err u504))
(define-constant ERR-OPERATION-FAILED (err u505))
(define-constant ERR-INSUFFICIENT-ACTIVITY (err u506))
(define-constant ERR-PARTICIPANT-MISSING (err u507))
(define-constant ERR-ZERO-ACTIVITY (err u508))
(define-constant ERR-ALREADY-CLAIMED (err u509))
(define-constant ERR-NO-TOKENS (err u510))
(define-constant ERR-INVALID-AMOUNT (err u511))

(define-constant network-operator tx-sender)
(define-constant wellness-badge-uri "https://healthchain.fit/badge")
(define-constant wellness-milestone u6)
(define-constant vitality-boost u18)
(define-constant weekly-window u1008)
(define-constant streak-bonus-threshold u4)

(define-data-var min-activity-stake uint u350000)
(define-data-var total-wellness-value uint u0)
(define-data-var participant-count uint u0)
(define-data-var network-online bool true)
(define-data-var activity-counter uint u0)
(define-data-var daily-reward-pool uint u0)

(define-map participant-wellness principal 
  {vitality-score: uint, activities-logged: uint, last-checkin: uint, 
   wellness-reward-taken: bool, consistency-score: uint})

(define-map activity-ledger uint 
  {participant: principal, stake: uint, logged-block: uint, 
   record-id: uint, activity-category: (optional (string-ascii 64))})

(define-map daily-claims principal {last-claim-block: uint, total-claimed: uint})

(define-fungible-token vitality-token)

(define-private (operator-only) (is-eq tx-sender network-operator))

(define-private (get-wellness-data (user principal))
  (default-to {vitality-score: u0, activities-logged: u0, last-checkin: u0, 
               wellness-reward-taken: false, consistency-score: u0}
              (map-get? participant-wellness user)))

(define-private (update-wellness-metrics (user principal) (stake uint))
  (let ((data (get-wellness-data user))
        (new-activity-count (+ (get activities-logged data) u1))
        (new-vitality (+ (get vitality-score data) stake))
        (prev-checkin (get last-checkin data))
        (new-consistency (if (< (- block-height prev-checkin) weekly-window)
                           (+ (get consistency-score data) u1) u1)))
    (map-set participant-wellness user
      {vitality-score: new-vitality, activities-logged: new-activity-count, 
       last-checkin: block-height, wellness-reward-taken: (get wellness-reward-taken data), 
       consistency-score: new-consistency})))

(define-public (log-activity (stake uint) (category (optional (string-ascii 64))))
  (begin
    (asserts! (var-get network-online) ERR-NETWORK-OFFLINE)
    (asserts! (> stake u0) ERR-ZERO-ACTIVITY)
    (asserts! (>= stake (var-get min-activity-stake)) ERR-ACTIVITY-MINIMAL)
    (try! (stx-transfer? stake tx-sender (as-contract tx-sender)))
    (var-set total-wellness-value (+ (var-get total-wellness-value) stake))
    (update-wellness-metrics tx-sender stake)
    (try! (ft-mint? vitality-token stake tx-sender))
    (map-set activity-ledger (var-get activity-counter)
      {participant: tx-sender, stake: stake, logged-block: block-height, 
       record-id: (var-get activity-counter), activity-category: category})
    (var-set activity-counter (+ (var-get activity-counter) u1))
    (if (is-eq (get activities-logged (get-wellness-data tx-sender)) u1)
        (var-set participant-count (+ (var-get participant-count) u1)) true)
    (ok true)))

(define-public (redeem-wellness-bonus)
  (let ((data (get-wellness-data tx-sender)))
    (begin
      (asserts! (var-get network-online) ERR-NETWORK-OFFLINE)
      (asserts! (>= (get vitality-score data) 
        (* (var-get min-activity-stake) wellness-milestone)) ERR-INSUFFICIENT-ACTIVITY)
      (asserts! (not (get wellness-reward-taken data)) ERR-WELLNESS-GRANTED)
      (map-set participant-wellness tx-sender (merge data {wellness-reward-taken: true}))
      (try! (ft-mint? vitality-token 
        (/ (get vitality-score data) vitality-boost) tx-sender))
      (ok true))))

(define-public (modify-min-stake (new-min uint))
  (begin
    (asserts! (operator-only) ERR-NOT-OPERATOR)
    (asserts! (> new-min u0) ERR-ZERO-ACTIVITY)
    (var-set min-activity-stake new-min)
    (ok true)))

(define-public (toggle-network)
  (begin
    (asserts! (operator-only) ERR-NOT-OPERATOR)
    (var-set network-online (not (var-get network-online)))
    (ok true)))

(define-public (extract-funds (amount uint))
  (begin
    (asserts! (operator-only) ERR-NOT-OPERATOR)
    (asserts! (> amount u0) ERR-ZERO-ACTIVITY)
    (try! (as-contract (stx-transfer? amount tx-sender network-operator)))
    (ok true)))

;; NEW FUNCTION 1: Claim streak bonus for consistent activity
(define-public (claim-streak-bonus)
  (let ((data (get-wellness-data tx-sender))
        (streak (get consistency-score data)))
    (begin
      (asserts! (var-get network-online) ERR-NETWORK-OFFLINE)
      (asserts! (>= streak streak-bonus-threshold) ERR-INSUFFICIENT-ACTIVITY)
      (asserts! (> (get activities-logged data) u0) ERR-PARTICIPANT-MISSING)
      (let ((bonus-amount (* streak u50000)))
        (try! (ft-mint? vitality-token bonus-amount tx-sender))
        (map-set participant-wellness tx-sender 
          (merge data {consistency-score: u0}))
        (ok bonus-amount)))))

;; NEW FUNCTION 2: Transfer vitality tokens between users
(define-public (transfer-vitality (amount uint) (recipient principal))
  (begin
    (asserts! (var-get network-online) ERR-NETWORK-OFFLINE)
    (asserts! (> amount u0) ERR-ZERO-ACTIVITY)
    (asserts! (is-standard recipient) ERR-INVALID-PARTICIPANT)
    (try! (ft-transfer? vitality-token amount tx-sender recipient))
    (ok true)))

;; NEW FUNCTION 3: Burn vitality tokens for daily reward claim
(define-public (burn-for-daily-reward (token-amount uint))
  (let ((claim-info (default-to {last-claim-block: u0, total-claimed: u0}
                                (map-get? daily-claims tx-sender)))
        (blocks-since-claim (- block-height (get last-claim-block claim-info))))
    (begin
      (asserts! (var-get network-online) ERR-NETWORK-OFFLINE)
      (asserts! (> token-amount u0) ERR-ZERO-ACTIVITY)
      (asserts! (>= blocks-since-claim u144) ERR-ALREADY-CLAIMED)
      (try! (ft-burn? vitality-token token-amount tx-sender))
      (let ((reward-amount (/ (* token-amount u12) u10)))
        (try! (as-contract (stx-transfer? reward-amount tx-sender tx-sender)))
        (map-set daily-claims tx-sender 
          {last-claim-block: block-height, 
           total-claimed: (+ (get total-claimed claim-info) reward-amount)})
        (ok reward-amount)))))

;; NEW FUNCTION 4: Get leaderboard position based on vitality score
(define-read-only (get-user-rank (user principal))
  (let ((user-data (get-wellness-data user))
        (user-score (get vitality-score user-data)))
    (ok {
      vitality-score: user-score,
      activities-logged: (get activities-logged user-data),
      consistency-score: (get consistency-score user-data),
      wellness-level: (if (>= user-score (* (var-get min-activity-stake) u20))
                        "Elite"
                        (if (>= user-score (* (var-get min-activity-stake) u10))
                          "Advanced"
                          (if (>= user-score (* (var-get min-activity-stake) u5))
                            "Intermediate"
                            "Beginner")))
    })))

(define-read-only (get-participant-data (user principal))
  (match (map-get? participant-wellness user)
    info (ok info)
    ERR-PARTICIPANT-MISSING))

(define-read-only (get-activity-record (id uint))
  (match (map-get? activity-ledger id)
    record (ok record)
    ERR-PARTICIPANT-MISSING))

(define-read-only (network-health-stats)
  (ok {total-value: (var-get total-wellness-value),
       participants: (var-get participant-count),
       min-stake: (var-get min-activity-stake),
       online: (var-get network-online),
       activities: (var-get activity-counter)}))

(define-read-only (get-vitality-balance (user principal))
  (ok (ft-get-balance vitality-token user)))

(define-read-only (get-daily-claim-info (user principal))
  (ok (default-to {last-claim-block: u0, total-claimed: u0}
                  (map-get? daily-claims user))))