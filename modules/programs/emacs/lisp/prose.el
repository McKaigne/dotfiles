;;; prose.el -*- lexical-binding: t -*-

(defun nixmacs-prose-table (&rest groups)
  "Return a word table from GROUPS, pairs of a tag and a string of words."
  (let ((table (make-hash-table :test #'equal :size 2000)))
    (while groups
      (let ((tag (pop groups)))
        (dolist (word (split-string (pop groups)))
          (puthash word tag table))))
    table))

(defconst nixmacs-prose-lexicon
  (nixmacs-prose-table
   'det "the a an my your his its our their every each either neither another
         some any no such whose much several both all"
   'prep "about above across after against along amid among around as at before
          behind below beneath beside besides between beyond by despite down
          during except for from in inside into like near of off on onto out
          outside over past since through throughout till to toward towards
          under underneath until unto up upon via with within without"
   'conj "and but or nor yet because although though while whereas if unless
          whether than so when where whenever wherever once"
   'pron "i me myself you yourself yourselves he him himself she herself it
          itself we us ourselves they them themselves mine yours hers ours
          theirs who whom whoever whatever someone somebody something anyone
          anybody anything everyone everybody everything nobody nothing none
          one i'm you're he's she's it's we're they're i've you've we've
          they've i'd you'd he'd she'd we'd they'd i'll you'll he'll she'll
          we'll they'll that's there's here's what's who's"
   'pointer "this that these those which what her"
   'verb "am is are was were be been being have has had having do does did
          will would shall should can could may might must ought isn't aren't
          wasn't weren't don't doesn't didn't won't wouldn't can't couldn't
          shouldn't haven't hasn't hadn't mustn't let's
          say said go goes went gone come came see saw seen take took taken
          make made know knew known think thought get got gotten give gave given
          find found tell told feel felt become became leave left put mean meant
          keep kept let begin began begun seem help show hear heard run ran hold
          held bring brought write wrote written sit sat stand stood lose lost
          pay paid meet met lead led speak spoke spoken read grow grew grown
          fall fell fallen send sent build built buy bought catch caught teach
          taught fight fought sleep slept drink drank drunk eat ate eaten drive
          drove driven ride rode ridden rise rose risen wake woke woken wear wore
          worn break broke broken choose chose chosen forget forgot forgotten
          hide hid hidden shake shook shaken steal stole stolen swim swam swum
          sing sang sung ring rang rung throw threw thrown fly flew flown draw
          drew drawn lie lay lain laid cut hit shut hurt cost set sink sank sunk
          spin spun stick stuck strike struck swing swung tear tore torn bite
          bit bitten freeze froze frozen dig dug feed fed flee fled hang hung
          kneel knelt leap leapt lit slide slid spend spent spread sweep swept
          weep wept win won look turn walk want need like love hate try ask
          call move live believe remember happen open close stop start wait
          watch reach pull push smile nod laugh cry stare whisper shout breathe
          sigh grab touch kiss wonder glance step climb carry drop follow
          answer realize notice kill die care hope fear wish seem"
   'adv "not never always often sometimes usually seldom rarely ever very too
         quite rather almost already still just even also again soon now then
         here there today tomorrow yesterday tonight away back twice perhaps
         maybe instead anyway together else ago later forward forth well
         indeed somewhat everywhere anywhere nowhere somewhere upstairs
         downstairs abroad apart aside only more most less least"
   'adj "good bad big small little large great old new young long short high low
         tall wide deep dark light bright cold hot warm cool soft hard quiet loud
         strong weak fine nice sure true false real full empty whole free clear
         black white red blue green yellow gray grey brown pink purple pale thin
         thick fat rich poor fair kind cruel wild calm sharp dull rough smooth
         sweet bitter sour wet dry clean dirty heavy slow quick early late last
         next same other own first second third main certain entire alone alive
         dead ready busy happy sad angry glad afraid able strange odd simple
         plain proud brave pretty ugly lovely lonely friendly silly holy likely
         deadly lively elderly costly sacred wicked naked beloved"
   'noun "family reply supply ally belly jelly bully lily butterfly assembly
          monopoly anomaly melancholy rally folly thing morning evening ceiling
          king ring wing string spring bed seed speed shed hundred sled moment"))

(defconst nixmacs-prose-suffixes
  '(("tion" . noun) ("sion" . noun) ("ment" . noun) ("ness" . noun)
    ("ship" . noun) ("hood" . noun) ("ance" . noun) ("ence" . noun)
    ("ity" . noun) ("ism" . noun) ("dom" . noun)
    ("ical" . adj) ("able" . adj) ("ible" . adj) ("less" . adj) ("ous" . adj)
    ("ful" . adj) ("ive" . adj) ("ish" . adj) ("ic" . adj)
    ("ing" . verb) ("ize" . verb) ("ify" . verb) ("ed" . verb) ("ly" . adv)))

(defun nixmacs-prose-normalize (word)
  "Return WORD lowercased, with curly apostrophes made straight."
  (string-replace "’" "'" (downcase word)))

(defun nixmacs-prose-suffix-tag (word)
  "Return the tag WORD's suffix suggests, or nil."
  (seq-some (lambda (rule)
              (and (string-suffix-p (car rule) word)
                   (> (length word) (+ 2 (length (car rule))))
                   (cdr rule)))
            nixmacs-prose-suffixes))

(defun nixmacs-prose-base-tag (word)
  "Return (TAG . SOURCE) for WORD on its own; SOURCE is lexicon, suffix or guess."
  (let ((word (nixmacs-prose-normalize word)))
    (when (string-suffix-p "'s" word)
      (setq word (substring word 0 -2)))
    (if-let* ((tag (gethash word nixmacs-prose-lexicon)))
        (cons tag 'lexicon)
      (if-let* ((tag (nixmacs-prose-suffix-tag word)))
          (cons tag 'suffix)
        (let ((stem (and (string-suffix-p "s" word)
                         (not (string-suffix-p "ss" word))
                         (seq-some (lambda (stem) (gethash stem nixmacs-prose-lexicon))
                                   (list (substring word 0 -1)
                                         (and (string-suffix-p "es" word)
                                              (substring word 0 -2)))))))
          (if (eq stem 'verb)
              (cons 'verb 'suffix)
            (cons 'noun 'guess)))))))

(defconst nixmacs-prose-word-regexp "[[:alpha:]]+\\(?:['’][[:alpha:]]+\\)*")

(defun nixmacs-prose-previous-word (pos)
  "Return the word just before POS, separated from it only by spaces."
  (save-excursion
    (goto-char pos)
    (skip-chars-backward " \t")
    (when (and (< (point) pos)
               (looking-back nixmacs-prose-word-regexp (line-beginning-position) t))
      (match-string-no-properties 0))))

(defun nixmacs-prose-next-word (pos)
  "Return the word just after POS, separated from it only by spaces."
  (save-excursion
    (goto-char pos)
    (when (looking-at (concat "[ \t]+\\(" nixmacs-prose-word-regexp "\\)"))
      (match-string-no-properties 1))))

(defun nixmacs-prose-tag (word beg end)
  "Return the class of WORD between BEG and END, read with its neighbors."
  (let* ((base (nixmacs-prose-base-tag word))
         (tag (car base))
         (previous (nixmacs-prose-previous-word beg))
         (next (nixmacs-prose-next-word end))
         (before (and previous
                      (if (equal (nixmacs-prose-normalize previous) "her")
                          'det
                        (car (nixmacs-prose-base-tag previous)))))
         (after (and next (car (nixmacs-prose-base-tag next)))))
    (cond ((eq tag 'pointer)
           (cond ((and (equal (nixmacs-prose-normalize word) "that")
                       (eq after 'pron))
                  'conj)
                 ((memq after '(noun adj)) 'det)
                 (t 'pron)))
          ((and (eq before 'det) (eq tag 'verb)
                (not (eq (cdr base) 'lexicon)))
           'noun)
          ((and (eq before 'det) (eq (cdr base) 'guess)
                (eq after 'noun))
           'adj)
          ((and previous (equal (nixmacs-prose-normalize previous) "to")
                (eq (cdr base) 'guess))
           'verb)
          (t tag))))

(defconst nixmacs-word-colors
  '((nixmacs-word-noun . font-lock-type-face)
    (nixmacs-word-verb . font-lock-function-name-face)
    (nixmacs-word-adj . font-lock-variable-name-face)
    (nixmacs-word-adv . font-lock-keyword-face)
    (nixmacs-word-conj . font-lock-constant-face)
    (nixmacs-word-pron . font-lock-builtin-face)
    (nixmacs-dialogue . font-lock-string-face)))

(dolist (face nixmacs-word-colors)
  (custom-declare-face (car face) '((t))
                       (format "Prose face colored like `%s'." (cdr face))))

(defconst nixmacs-word-classes
  '(("nouns" . noun) ("verbs" . verb) ("adjectives" . adj) ("adverbs" . adv)
    ("conjunctions" . conj) ("pronouns" . pron)))

(defvar nixmacs-word-pronouns nil
  "Non-nil gives pronouns their own color; otherwise they count as nouns.")
(defvar nixmacs-word-focus nil
  "The one word class left colored, or nil for all of them.")

(defconst nixmacs-prose-skip-faces
  '(org-block org-block-begin-line org-block-end-line org-code org-verbatim
    org-meta-line org-table org-drawer org-special-keyword org-property-value
    org-document-info-keyword org-tag org-date org-link org-latex-and-related))

(defun nixmacs-prose-skip-p (pos)
  "Return non-nil when POS is in code, markup or metadata rather than prose."
  (seq-some (lambda (face) (memq face nixmacs-prose-skip-faces))
            (ensure-list (get-text-property pos 'face))))

(defvar nixmacs-prose-face nil)
(defvar nixmacs-prose-help nil)
(defvar nixmacs-prose-mark-face nil)

(defun nixmacs-word-face (word beg end)
  "Return the face for WORD between BEG and END, or nil to leave it plain."
  (let ((class (nixmacs-prose-tag word beg end)))
    (when (and (eq class 'pron) (not nixmacs-word-pronouns))
      (setq class 'noun))
    (when (memq class '(noun verb adj adv conj pron))
      (if (and nixmacs-word-focus (not (eq class nixmacs-word-focus)))
          'nixmacs-faded
        (intern (format "nixmacs-word-%s" class))))))

(defun nixmacs-word-matcher (limit)
  "Find the next word before LIMIT that gets a word color."
  (let (face)
    (while (and (not face) (re-search-forward nixmacs-prose-word-regexp limit t))
      (let ((data (match-data))
            (beg (match-beginning 0))
            (end (match-end 0)))
        (unless (remq 'nixmacs-dialogue (ensure-list (get-text-property beg 'face)))
          (setq face (nixmacs-word-face (match-string-no-properties 0) beg end)))
        (set-match-data data)))
    (when face
      (setq nixmacs-prose-face face)
      t)))

(defun nixmacs-prose-regexp-matcher (regexp &optional group case-sensitive)
  "Return a matcher for REGEXP outside code; it marks GROUP, or the whole match."
  (lambda (limit)
    (let ((case-fold-search (not case-sensitive))
          found)
      (while (and (not found) (re-search-forward regexp limit t))
        (unless (nixmacs-prose-skip-p (match-beginning (or group 0)))
          (setq found t)))
      (when (and found group)
        (set-match-data (list (match-beginning group) (match-end group))))
      found)))

(defconst nixmacs-dialogue-quote-regexp
  "\"[^\"\n]*\\(?:\"\\|$\\)\\|“[^”\n]*\\(?:”\\|$\\)")

(defconst nixmacs-dialogue-thought-regexp
  "\\(?:^\\|[[:space:](“\"—]\\)\\(/[^/[:space:]\n]\\(?:[^/\n]*[^/[:space:]\n]\\)?/\\)\\(?:[[:space:].,;:!?)”\"’—–-]\\|$\\)")

(defun nixmacs-prose-queue-matcher (finder)
  "Return a matcher that walks, line by line, the marks FINDER returns.
FINDER takes a line's start and end and returns (BEG END HELP [FACE]) marks."
  (let (queue)
    (lambda (limit)
      (unless (or queue (bolp))
        (forward-line 1))
      (while (and (not queue) (< (point) limit))
        (setq queue (funcall finder (point) (line-end-position)))
        (unless queue
          (forward-line 1)))
      (when-let* ((mark (pop queue)))
        (goto-char (nth 0 mark))
        (set-match-data (list (nth 0 mark) (nth 1 mark)))
        (setq nixmacs-prose-help (nth 2 mark)
              nixmacs-prose-mark-face (nth 3 mark))
        t))))

(defconst nixmacs-prose-fillers
  '("just" "really" "actually" "basically" "simply" "totally" "somehow"
    "suddenly" "definitely" "certainly" "probably" "absolutely" "honestly"
    "seriously" "pretty much" "kind of" "sort of" "a bit" "a little bit"
    "in order to" "the fact that" "began to" "started to" "seemed to"
    "very" "quite" "rather" "fairly" "extremely" "incredibly" "remarkably"
    "completely" "literally" "clearly" "obviously" "relatively" "largely"
    "mostly" "various" "several" "many" "few" "huge" "tiny" "vast"
    "significantly" "substantially" "interestingly" "surprisingly"))

(defconst nixmacs-prose-participles
  '("arisen" "awoken" "beaten" "become" "begun" "bent" "bitten" "bled" "blown"
    "born" "borne" "bought" "bound" "bred" "broken" "brought" "built" "burnt"
    "caught" "chosen" "clung" "come" "crept" "dealt" "done" "drawn" "dreamt"
    "driven" "drunk" "dug" "eaten" "fallen" "fed" "felt" "fled" "flown" "flung"
    "forbidden" "forgiven" "forgotten" "forsaken" "fought" "found" "frozen"
    "given" "gone" "gotten" "ground" "grown" "heard" "held" "hidden" "hung"
    "hurt" "kept" "knelt" "known" "laid" "lain" "led" "left" "lent" "lost"
    "made" "meant" "met" "mistaken" "overcome" "overtaken" "overthrown" "paid"
    "proven" "ridden" "risen" "rung" "run" "said" "seen" "sent" "sewn" "shaken"
    "shed" "shone" "shot" "shown" "shrunk" "shut" "slain" "slept" "slid" "slung"
    "sold" "sought" "sown" "sped" "spent" "spilt" "spoken" "spun" "sprung"
    "stolen" "stood" "struck" "strung" "stuck" "stung" "sung" "sunk" "swept"
    "sworn" "swollen" "swum" "swung" "taken" "taught" "thought" "thrown"
    "told" "torn" "trodden" "understood" "upheld" "woken" "won" "worn" "woven"
    "wound" "written" "wrung"))

(defconst nixmacs-prose-passive-regexp
  (concat "\\b\\(?:am\\|is\\|are\\|was\\|were\\|be\\|been\\|being\\)"
          "[[:space:]]+\\(?:[[:word:]]+ly[[:space:]]+\\)?"
          "\\(?:[[:word:]]+ed\\|" (regexp-opt nixmacs-prose-participles) "\\)\\b"))

(defconst nixmacs-prose-doubled-regexp
  "\\b\\([[:word:]]+\\)[[:space:]]+\\1\\b")

(defconst nixmacs-prose-cliches
  '("at the end of the day" "all of a sudden" "in the nick of time"
    "against all odds" "avoid it like the plague" "better late than never"
    "bite the bullet" "bit the bullet" "break the ice" "broke the ice"
    "calm before the storm" "cold as ice" "dead as a doornail"
    "easier said than done" "every cloud has a silver lining" "fit as a fiddle"
    "frozen in fear" "froze in fear" "heart of gold" "heart skipped a beat"
    "* heart pounded in * chest" "* heart raced" "held * breath"
    "let out a breath * didn't know" "a chill ran down * spine"
    "a shiver ran down * spine" "sent shivers down * spine" "blood ran cold"
    "in the blink of an eye" "it goes without saying" "last but not least"
    "love at first sight" "only time will tell" "quiet as a mouse"
    "read between the lines" "time stood still" "time heals all wounds"
    "under the weather" "when all is said and done" "white as a sheet"
    "pale as a ghost" "dark and stormy night" "it was all a dream"
    "little did * know" "the calm before the storm" "a perfect storm"
    "out of the blue" "on cloud nine" "over the moon" "head over heels"
    "tip of the iceberg" "the elephant in the room" "think outside the box"
    "the writing on the wall" "a blessing in disguise" "a matter of time"
    "at a loss for words" "brave new world" "busy as a bee" "clear as day"
    "crystal clear" "cool as a cucumber" "dead tired" "deafening silence"
    "every fiber of * being" "eyes like saucers" "fall on deaf ears"
    "fell on deaf ears" "few and far between" "flat as a pancake"
    "gut feeling" "hard as nails" "hit the ground running" "in the same boat"
    "kill two birds with one stone" "light as a feather" "like a moth to a flame"
    "lost track of time" "needle in a haystack" "no time like the present"
    "nerves of steel" "old as the hills" "only human" "plenty of fish in the sea"
    "quick as lightning" "rolled * eyes" "sigh of relief" "slept like a log"
    "sleep like a log" "smooth as silk" "stopped dead in * tracks"
    "stubborn as a mule" "survival of the fittest" "take a deep breath"
    "took a deep breath" "the moment of truth" "the rest is history"
    "the world stood still" "throw caution to the wind" "tossed and turned"
    "until the bitter end" "we need to talk" "what doesn't kill you"
    "you're not going to believe" "i have a bad feeling about this"
    "it's not what it looks like" "this changes everything"
    "without further ado" "worth * weight in gold" "a force to be reckoned with"))

(defconst nixmacs-prose-confusions
  '(("\\b\\(?:could\\|should\\|would\\|must\\|might\\) of\\b" . "Did you mean “have”?")
    ("\\b\\(?:more\\|less\\|better\\|worse\\|rather\\|other\\|larger\\|smaller\\|faster\\|older\\|younger\\|taller\\|stronger\\) then\\b"
     . "Did you mean “than”?")
    ("\\bits \\(?:a\\|an\\|the\\|not\\|been\\|going\\|just\\|all\\|never\\|always\\|okay\\|fine\\)\\b"
     . "Did you mean “it's” (it is)?")
    ("\\bit's own\\b" . "Did you mean “its” (belonging to it)?")
    ("\\byour \\(?:welcome\\|going\\|not\\|being\\|so\\|too\\|a\\|the\\)\\b"
     . "Did you mean “you're” (you are)?")
    ("\\b\\(?:there\\|they're\\) own\\b" . "Did you mean “their”?")
    ("\\bwhose \\(?:going\\|been\\|there\\|that\\)\\b" . "Did you mean “who's” (who is)?")
    ("\\blose \\(?:fitting\\|ends\\|threads?\\|strands?\\|change\\)\\b" . "Did you mean “loose”?")
    ("\\bloose \\(?:weight\\|track\\|sight\\|control\\|hope\\|touch\\)\\b" . "Did you mean “lose”?")
    ("\\b\\(?:an\\|the\\) affect\\b" . "Did you mean “effect” (the result)?")
    ("\\beffected by\\b" . "Did you mean “affected”?")
    ("\\bweather or not\\b" . "Did you mean “whether”?")
    ("\\bsneak peak\\b" . "Did you mean “peek”?")
    ("\\bpeaked \\(?:my\\|his\\|her\\|their\\|your\\|our\\) \\(?:interest\\|curiosity\\)"
     . "Did you mean “piqued”?")
    ("\\bfree reign\\b" . "Did you mean “rein”?")
    ("\\bbaited breath\\b" . "Did you mean “bated”?")
    ("\\bwreck havoc\\b" . "Did you mean “wreak”?")
    ("\\bintensive purposes\\b" . "Did you mean “intents and purposes”?")
    ("\\bdeep seeded\\b" . "Did you mean “deep-seated”?")
    ("\\balot\\b" . "Did you mean “a lot”?")
    ("\\bcould care less\\b" . "Did you mean “couldn't care less”?")
    ("\\bbreath \\(?:in\\|out\\|deeply\\|again\\)\\b" . "Did you mean “breathe” (the verb)?")
    ("\\b\\(?:a\\|deep\\|her\\|his\\|my\\|their\\) breathe\\b" . "Did you mean “breath” (the noun)?")
    ("\\bprinciple \\(?:reason\\|cause\\|character\\|investigator\\|dancer\\)\\b"
     . "Did you mean “principal” (main)?")
    ("\\bcompliments? \\(?:each other\\|the outfit\\|nicely\\)\\b" . "Did you mean “complement”?")
    ("\\bstationary \\(?:shop\\|store\\|supplies\\)\\b" . "Did you mean “stationery” (paper)?")
    ("\\bpassed \\(?:midnight\\|noon\\|the point\\)\\b" . "Did you mean “past”?")
    ("\\bshe's \\(?:own\\)\\b\\|\\bhe's own\\b" . "Did you mean “his” or “her”?")))

(defconst nixmacs-prose-common
  (split-string
   "about after again against almost along already although always another
    anything around asked away because become before began behind being
    believe better between beyond called cannot carefully coming course
    could didn't different doesn't door during enough every everything eyes
    face father feeling finally first found friend getting going great
    ground hands having heard heart herself himself house instead itself
    knew know knowing large later least leave leaving left little looked
    looking makes making maybe might minute minutes moment mother myself
    never night nothing number other others outside people perhaps place
    pulled really right room said says second seemed seeing should since
    small something sometimes somewhere started still stood story taking
    there these thing things think thinking those though thought three
    through today together told toward towards turned under until voice
    walked wanted wasn't watched water where which while whole without
    woman women world would wouldn't years yourself"))

(defun nixmacs-prose-sentences (beg end)
  "Return the sentences between BEG and END as (START STOP WORDS) lists."
  (save-excursion
    (goto-char beg)
    (skip-chars-forward " \t")
    (let (sentences)
      (while (< (point) end)
        (let ((start (point))
              (stop (if (re-search-forward "[.!?…]+[\"”’)]*\\(?:[ \t]+\\|$\\)" end t)
                        (match-end 0)
                      end)))
          (goto-char stop)
          (let ((words (count-words start stop)))
            (when (> words 0)
              (push (list start (save-excursion (goto-char stop)
                                                (skip-chars-backward " \t")
                                                (point))
                          words)
                    sentences)))
          (when (= stop end) (goto-char end))))
      (nreverse sentences))))

(defconst nixmacs-prose-rhythm-bands
  '((7 short "short") (16 medium "medium") (25 long "long") (nil very-long "very long"))
  "Sentence length bands for the rhythm tint: (MAX-WORDS NAME LABEL).")

(defun nixmacs-prose-rhythm (beg end)
  "Tint each sentence between BEG and END, and the space after it, by its length band."
  (unless (or (nixmacs-prose-skip-p beg)
              (and (derived-mode-p 'org-mode)
                   (save-excursion (goto-char beg)
                                   (or (org-at-heading-p) (looking-at-p "[ \t]*#\\+")))))
    (mapcar (lambda (sentence)
              (let ((band (seq-find (lambda (band)
                                      (or (null (car band)) (<= (nth 2 sentence) (car band))))
                                    nixmacs-prose-rhythm-bands)))
                (list (nth 0 sentence)
                      (save-excursion (goto-char (nth 1 sentence))
                                      (skip-chars-forward " \t" end)
                                      (point))
                      (format "%d words: %s sentence" (nth 2 sentence) (nth 2 band))
                      (intern (format "nixmacs-prose-rhythm-%s" (nth 1 band))))))
            (nixmacs-prose-sentences beg end))))

(defun nixmacs-prose-repeats (beg end)
  "Mark uncommon words between BEG and END used again within about 200 words."
  (save-excursion
    (goto-char beg)
    (let ((case-fold-search t)
          marks)
      (while (re-search-forward nixmacs-prose-word-regexp end t)
        (let* ((word-beg (match-beginning 0))
               (word-end (match-end 0))
               (word (match-string-no-properties 0))
               (key (nixmacs-prose-normalize word)))
          (when (and (length> key 4)
                     (not (char-uppercase-p (aref word 0)))
                     (not (gethash key nixmacs-prose-lexicon))
                     (not (member key nixmacs-prose-common))
                     (not (nixmacs-prose-skip-p word-beg)))
            (save-excursion
              (goto-char word-beg)
              (when (re-search-backward (concat "\\b" (regexp-quote word) "\\b")
                                        (max (point-min) (- word-beg 1200)) t)
                (push (list word-beg word-end
                            (format "“%s” also appears %d words earlier"
                                    word (count-words (point) word-beg)))
                      marks))))))
      (nreverse marks))))

(defconst nixmacs-prose-vague-regexp
  "\\(?:^\\|[.!?…][\"”’]?[ \t]+\\)\\(\\(?:This\\|That\\|These\\|Those\\)[ \t]+\\(?:is\\|was\\|are\\|were\\|has\\|had\\|have\\|will\\|would\\|can\\|could\\|made\\|makes\\|meant\\|means\\|shows\\|showed\\|seems\\|seemed\\|led\\|leads\\|caused\\|causes\\|happened\\|happens\\)\\)\\b")

(defun nixmacs-prose-phrase-regexp (phrases)
  "Return a regexp matching PHRASES as whole words; * stands for any one word."
  (concat "\\b\\(?:"
          (mapconcat (lambda (phrase)
                       (mapconcat (lambda (word)
                                    (if (equal word "*")
                                        nixmacs-prose-word-regexp
                                      (string-replace "'" "['’]" (regexp-quote word))))
                                  (split-string phrase) "[[:space:]]+"))
                     phrases "\\|")
          "\\)\\b"))

(defconst nixmacs-prose-checks-available
  '((rhythm "Sentence rhythm" nil)
    (filler "Filler words" "Filler word: cut it or say it plainer")
    (passive "Passive voice" "Passive voice: say who does it")
    (doubled "Lexical illusions" "The same word twice in a row")
    (cliche "Clichés" "Cliché: say it your own way")
    (confused "Commonly misused" nil)
    (repeat "Repetition radar" nil)
    (vague "Loose pronouns" "Loose pronoun: name what “this” or “that” is")))

(defvar nixmacs-prose-checks (mapcar #'car nixmacs-prose-checks-available)
  "Prose checks that mark text in `nixmacs-prose-check-mode'.")

(defconst nixmacs-prose-check-colors
  '((filler . warning) (passive . font-lock-type-face) (doubled . font-lock-builtin-face)
    (cliche . font-lock-keyword-face) (confused . error)
    (repeat . font-lock-variable-name-face) (vague . font-lock-function-name-face)))

(defconst nixmacs-prose-rhythm-colors
  '((short . success) (medium . font-lock-keyword-face)
    (long . font-lock-string-face) (very-long . error))
  "Theme faces whose colors tint each sentence length band.")

(pcase-dolist (`(,band . ,_) nixmacs-prose-rhythm-colors)
  (custom-declare-face (intern (format "nixmacs-prose-rhythm-%s" band)) '((t))
                       (format "Tint for %s sentences in the rhythm check." band)))

(dolist (check nixmacs-prose-checks-available)
  (custom-declare-face (intern (format "nixmacs-prose-%s" (car check)))
                       '((t))
                       (format "Face for the %s prose check." (downcase (nth 1 check)))))

(defun nixmacs-prose-faces (&rest _)
  "Color the word classes, set dialogue in semibold, underline checks, tint rhythm."
  (pcase-dolist (`(,face . ,source) nixmacs-word-colors)
    (set-face-attribute face nil :foreground (face-foreground source nil t)))
  (set-face-attribute 'nixmacs-dialogue nil :foreground 'unspecified :weight 'semibold)
  (pcase-dolist (`(,check . ,source) nixmacs-prose-check-colors)
    (set-face-attribute (intern (format "nixmacs-prose-%s" check)) nil
                        :underline (face-foreground source nil t)))
  (pcase-dolist (`(,band . ,source) nixmacs-prose-rhythm-colors)
    (set-face-attribute (intern (format "nixmacs-prose-rhythm-%s" band)) nil
                        :background (nixmacs-mix-colors (face-foreground source nil t)
                                                        (face-background 'default nil t)
                                                        0.22))))

(add-hook 'enable-theme-functions #'nixmacs-prose-faces 95)
(nixmacs-prose-faces)

(defun nixmacs-prose-check-matcher (check)
  "Return the font-lock matcher for CHECK."
  (pcase check
    ('filler (nixmacs-prose-regexp-matcher
              (nixmacs-prose-phrase-regexp nixmacs-prose-fillers)))
    ('passive (nixmacs-prose-regexp-matcher nixmacs-prose-passive-regexp))
    ('doubled (nixmacs-prose-regexp-matcher nixmacs-prose-doubled-regexp))
    ('cliche (nixmacs-prose-regexp-matcher
              (nixmacs-prose-phrase-regexp nixmacs-prose-cliches)))
    ('confused
     (let ((matchers (mapcar (lambda (rule)
                               (cons (nixmacs-prose-regexp-matcher (car rule)) (cdr rule)))
                             nixmacs-prose-confusions)))
       (nixmacs-prose-queue-matcher
        (lambda (beg end)
          (let (marks)
            (pcase-dolist (`(,matcher . ,help) matchers)
              (save-excursion
                (goto-char beg)
                (while (funcall matcher end)
                  (push (list (match-beginning 0) (match-end 0) help) marks))))
            (sort marks :key #'car))))))
    ('rhythm (nixmacs-prose-queue-matcher #'nixmacs-prose-rhythm))
    ('repeat (nixmacs-prose-queue-matcher #'nixmacs-prose-repeats))
    ('vague (nixmacs-prose-regexp-matcher nixmacs-prose-vague-regexp 1 t))))

(defvar-local nixmacs-prose-keywords nil)

(defun nixmacs-prose-keywords ()
  "Return the font-lock keywords for this buffer's prose modes, in order."
  (append
   (when (bound-and-true-p nixmacs-dialogue-mode)
     `((,(nixmacs-prose-regexp-matcher nixmacs-dialogue-quote-regexp)
        (0 'nixmacs-dialogue prepend))
       (,(nixmacs-prose-regexp-matcher nixmacs-dialogue-thought-regexp 1)
        (0 'nixmacs-dialogue prepend))))
   (when (bound-and-true-p nixmacs-word-colors-mode)
     '((nixmacs-word-matcher (0 nixmacs-prose-face append))))
   (when (bound-and-true-p nixmacs-prose-check-mode)
     (mapcar (lambda (check)
               (let ((face (intern (format "nixmacs-prose-%s" check)))
                     (help (nth 2 (assq check nixmacs-prose-checks-available))))
                 `(,(nixmacs-prose-check-matcher check)
                   (0 (list 'face ,(if (eq check 'rhythm) 'nixmacs-prose-mark-face `',face)
                            'help-echo ,(or help 'nixmacs-prose-help))
                      prepend))))
             (seq-filter (lambda (check) (memq check nixmacs-prose-checks))
                         (mapcar #'car nixmacs-prose-checks-available))))))

(defun nixmacs-prose-refresh ()
  "Install the keywords for this buffer's prose modes and refontify."
  (when nixmacs-prose-keywords
    (font-lock-remove-keywords nil nixmacs-prose-keywords))
  (setq nixmacs-prose-keywords (nixmacs-prose-keywords))
  (when nixmacs-prose-keywords
    (font-lock-add-keywords nil nixmacs-prose-keywords 'append)
    (add-to-list (make-local-variable 'font-lock-extra-managed-props) 'help-echo))
  (font-lock-flush))

(defun nixmacs-prose-eldoc (callback &rest _)
  "Show the prose check note at point through eldoc via CALLBACK."
  (let ((help (get-char-property (point) 'help-echo)))
    (when (stringp help)
      (funcall callback help))))

(define-minor-mode nixmacs-dialogue-mode
  "Set dialogue in quotes and /italic/ inner speech in semibold."
  :lighter nil
  (nixmacs-prose-refresh))

(define-minor-mode nixmacs-word-colors-mode
  "Color nouns, verbs, adjectives, adverbs and conjunctions, each its own way."
  :lighter nil
  (nixmacs-prose-refresh))

(define-minor-mode nixmacs-prose-check-mode
  "Underline filler, passive voice, clichés and other prose habits, and tint
each sentence by its length.
`nixmacs-prose-checks' picks which checks run."
  :lighter nil
  (if nixmacs-prose-check-mode
      (add-hook 'eldoc-documentation-functions #'nixmacs-prose-eldoc nil t)
    (remove-hook 'eldoc-documentation-functions #'nixmacs-prose-eldoc t))
  (nixmacs-prose-refresh))

(defun nixmacs-prose-refresh-all ()
  "Refontify every buffer that uses a prose mode."
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (when nixmacs-prose-keywords
        (nixmacs-prose-refresh)))))

(defun nixmacs-prose-toggle-check (check)
  "Turn the prose CHECK on or off everywhere."
  (interactive
   (list (let* ((choices (mapcar (lambda (check)
                                   (cons (format "%s %s"
                                                 (if (memq (car check) nixmacs-prose-checks)
                                                     "[on] " "[off]")
                                                 (nth 1 check))
                                         (car check)))
                                 nixmacs-prose-checks-available)))
           (alist-get (completing-read "Toggle check: " choices nil t) choices
                      nil nil #'equal))))
  (setq nixmacs-prose-checks
        (if (memq check nixmacs-prose-checks)
            (delq check nixmacs-prose-checks)
          (cons check nixmacs-prose-checks)))
  (nixmacs-prose-refresh-all)
  (message "%s %s" (nth 1 (assq check nixmacs-prose-checks-available))
           (if (memq check nixmacs-prose-checks) "on" "off")))

(pcase-dolist (`(,check ,label ,_) nixmacs-prose-checks-available)
  (defalias (intern (format "nixmacs-prose-toggle-%s" check))
    (lambda ()
      (interactive)
      (nixmacs-prose-toggle-check check))
    (format "Turn the %s check on or off everywhere." (downcase label))))

(defun nixmacs-word-colors-focus (class)
  "Keep only CLASS colored and fade the other word classes; nil colors them all."
  (interactive
   (list (alist-get (completing-read "Focus on: " (cons "all" (mapcar #'car nixmacs-word-classes))
                                     nil t)
                    nixmacs-word-classes nil nil #'equal)))
  (setq nixmacs-word-focus class)
  (when (and (eq class 'pron) (not nixmacs-word-pronouns))
    (setq nixmacs-word-pronouns t))
  (unless nixmacs-word-colors-mode
    (nixmacs-word-colors-mode 1))
  (nixmacs-prose-refresh-all))

(defun nixmacs-word-colors-pronouns ()
  "Give pronouns their own color, or count them with the nouns again."
  (interactive)
  (setq nixmacs-word-pronouns (not nixmacs-word-pronouns))
  (nixmacs-prose-refresh-all)
  (message "Pronouns %s" (if nixmacs-word-pronouns "have their own color" "count as nouns")))
