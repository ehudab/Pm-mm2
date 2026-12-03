;; TEST-AUX src/common-utils/utils.metta
;; TEST-AUX src/freq/components/candidate-patterns.metta
;; TEST-AUX src/freq/components/iterative-miner.metta
;; TEST-AUX src/freq/components/conjunction-expansion-triplet.metta
;; TEST-AUX src/freq/frequent-pattern-miner.metta
;; TEST-AUX src/miner/pattern-miner.metta
;; TEST-AUX src/surp/surp.metta
;; TEST-AUX data/ugly-sodaDrinker.metta

;; TEST-AUX src/miner/.env
;; TEST-AUX src/miner/prompt.metta


(exec (0)
  (, (ENV api_url $url)
     (ENV api_key $key)
     (ENV model $model)
     (INPUT BASE-PROMPT $base-prompt)
     (INPUT SPECIFIC-PROMPT $specific-prompt))
  (O
    (pure
      (LLM-CONFIG $config)
      $config
      (validate-input-config
        (llm_call $url $key $model (' ($base-prompt $specific-prompt)))))))

(exec (1)
  (, (LLM-CONFIG
       ((INPUT DB $db)
        (INPUT DB-SIZE $dbsize)
        (INPUT NORMALIZATION $normalization)
        (INPUT MIN-SUPPORT $minsupport)
        (INPUT MAX-SIZE $maxsize)
        (INPUT SUPPORT-MODE $supportmode)
        (INPUT SURP-MODE $surpmode))))
  (O
    (+ (INPUT DB $db))
    (+ (INPUT DB-SIZE $dbsize))
    (+ (INPUT NORMALIZATION $normalization))
    (+ (INPUT MIN-SUPPORT $minsupport))
    (+ (INPUT MAX-SIZE $maxsize))
    (+ (INPUT SUPPORT-MODE $supportmode))
    (+ (INPUT SURP-MODE $surpmode))
    (- (LLM-CONFIG
         ((INPUT DB $db)
          (INPUT DB-SIZE $dbsize)
          (INPUT NORMALIZATION $normalization)
          (INPUT MIN-SUPPORT $minsupport)
          (INPUT MAX-SIZE $maxsize)
          (INPUT SUPPORT-MODE $supportmode)
          (INPUT SURP-MODE $surpmode))))))





(INPUT SPECIFIC-PROMPT (
  ("Use database db with 60 items.")
  ("Enable normalization.")
  ("Set minimum support to 5.")
  ("Set maximum size to 3.")
  ("Use cached support mode.")
  ("Set surprise mode to none.")
))


(exec (2)
  (, (ENV api_url $url) (ENV api_key $key) (ENV model $model))
  (O (- (ENV api_url $url)) (- (ENV api_key $key)) (- (ENV model $model))))









(EXPECTED-RESULT general-pattern (frequent-pattern (, (Inheritance $a $b) (Inheritance $a $c) (Inheritance $a $d)) 593))
(EXPECTED-RESULT specific-pattern (frequent-pattern (, (Inheritance $a man) (Inheritance $a ugly) (Inheritance $a sodaDrinker)) 5))

(run-pattern-miner (Inheritance $x $y))

(exec (freq f000 call-pattern-miner)
  (, (run-pattern-miner (Inheritance $x $y))
     (DEF pattern-miner-fn $pattern-miner-p $pattern-miner-t))
  (O
    (+ (exec (freq f001 run-pattern-miner) $pattern-miner-p $pattern-miner-t))))
