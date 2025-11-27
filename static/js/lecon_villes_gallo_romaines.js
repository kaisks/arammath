(function () {
    'use strict';

    function init() {
        var React = window.React;
        var ReactDOM = window.ReactDOM;
        if (!React || !ReactDOM) {
            console.error("React n'est pas disponible pour la leçon gallo-romaine.");
            return;
        }

        var h = React.createElement;
        var useState = React.useState;
        var useEffect = React.useEffect;
        var useCallback = React.useCallback;
        var useRef = React.useRef;

        var Icons = {
            Volume2: function (props) {
                return h('svg', Object.assign({ xmlns: 'http://www.w3.org/2000/svg', viewBox: '0 0 24 24', fill: 'none', stroke: 'currentColor', strokeWidth: 2, strokeLinecap: 'round', strokeLinejoin: 'round' }, props),
                    h('polygon', { points: '11 5 6 9 2 9 2 15 6 15 11 19 11 5' }),
                    h('path', { d: 'M19.07 4.93a10 10 0 0 1 0 14.14' }),
                    h('path', { d: 'M15.54 8.46a5 5 0 0 1 0 7.07' })
                );
            },
            PlayCircle: function (props) {
                return h('svg', Object.assign({ xmlns: 'http://www.w3.org/2000/svg', viewBox: '0 0 24 24', fill: 'none', stroke: 'currentColor', strokeWidth: 2, strokeLinecap: 'round', strokeLinejoin: 'round' }, props),
                    h('circle', { cx: 12, cy: 12, r: 10 }),
                    h('polygon', { points: '10 8 16 12 10 16 10 8' })
                );
            },
            StopCircle: function (props) {
                return h('svg', Object.assign({ xmlns: 'http://www.w3.org/2000/svg', viewBox: '0 0 24 24', fill: 'none', stroke: 'currentColor', strokeWidth: 2, strokeLinecap: 'round', strokeLinejoin: 'round' }, props),
                    h('circle', { cx: 12, cy: 12, r: 10 }),
                    h('rect', { x: 9, y: 9, width: 6, height: 6 })
                );
            },
            RefreshCw: function (props) {
                return h('svg', Object.assign({ xmlns: 'http://www.w3.org/2000/svg', viewBox: '0 0 24 24', fill: 'none', stroke: 'currentColor', strokeWidth: 2, strokeLinecap: 'round', strokeLinejoin: 'round' }, props),
                    h('polyline', { points: '23 4 23 10 17 10' }),
                    h('polyline', { points: '1 20 1 14 7 14' }),
                    h('path', { d: 'M3.51 9a9 9 0 0 1 14.13-3.36L23 10' }),
                    h('path', { d: 'M20.49 15a9 9 0 0 1-14.13 3.36L1 14' })
                );
            },
            Award: function (props) {
                return h('svg', Object.assign({ xmlns: 'http://www.w3.org/2000/svg', viewBox: '0 0 24 24', fill: 'none', stroke: 'currentColor', strokeWidth: 2, strokeLinecap: 'round', strokeLinejoin: 'round' }, props),
                    h('circle', { cx: 12, cy: 8, r: 7 }),
                    h('polyline', { points: '8.21 13.89 7 23 12 20 17 23 15.79 13.88' })
                );
            }
        };

        var lessonScriptText = "Durant l'Antiquité, les Romains ont envahi la Gaule et les deux peuples ont appris à vivre ensemble. Chacun a tiré bénéfice des inventions de l'autre : c'est ce qu'on appelle l'époque gallo-romaine. Elle a duré cinq siècles, jusqu'à la chute de l'Empire romain en 476.";

        var monumentsGallery = [
            { title: 'Amphithéâtre', emoji: '🏟️', gradient: 'from-purple-500 to-purple-700', info: "Lieu de spectacles et de combats de gladiateurs, au centre de la vie publique." },
            { title: 'Forum', emoji: '🏛️', gradient: 'from-rose-500 to-red-500', info: "Grande place où se réunissaient les habitants pour discuter, commercer et rendre la justice." },
            { title: 'Aqueduc', emoji: '🌉', gradient: 'from-sky-500 to-cyan-500', info: "Pont qui transporte l'eau des montagnes jusqu'à la ville." },
            { title: 'Thermes', emoji: '🛁', gradient: 'from-teal-500 to-rose-500', info: "Bains publics où les habitants viennent se détendre et se rencontrer." },
            { title: 'Théâtre', emoji: '🎭', gradient: 'from-orange-500 to-amber-500', info: "Salle de spectacles pour écouter de la musique et voir des pièces de théâtre." }
        ];

        var vocabularyItems = [
            { term: 'La Gaule', definition: 'Nom donné par les Romains aux terres occupées par divers peuples.' },
            { term: 'Forum', definition: 'Grande place au centre de la ville.' },
            { term: 'Amphithéâtre', definition: 'Bâtiment ovale où avaient lieu des spectacles de gladiateurs.' },
            { term: 'Thermes', definition: 'Bâtiment où l’on vient se baigner.' },
            { term: 'Aqueduc', definition: 'Pont servant à acheminer l’eau d’un endroit à un autre.' }
        ];

        var matchingPairs = [
            { word: 'Forum', definition: 'Grande place centrale de la ville' },
            { word: 'Aqueduc', definition: 'Pont pour transporter l’eau' },
            { word: 'Amphithéâtre', definition: 'Bâtiment ovale où avaient lieu les combats' },
            { word: 'Thermes', definition: 'Bâtiment où l’on se baignait' },
            { word: 'La Gaule', definition: 'Nom de la France à l’époque romaine' }
        ];

        var quizQuestions = [
            {
                question: 'Combien de siècles a duré l’époque gallo-romaine ?',
                options: ['3 siècles', '5 siècles', '7 siècles', '10 siècles'],
                correct: '5 siècles'
            },
            {
                question: 'Qu’est-ce qu’un forum ?',
                options: ['Un temple', 'Une grande place centrale', 'Un bâtiment pour se baigner', 'Un pont'],
                correct: 'Une grande place centrale'
            },
            {
                question: 'Quelle invention vient des Gaulois ?',
                options: ['L’aqueduc', 'Le tonneau', 'L’amphithéâtre', 'Le forum'],
                correct: 'Le tonneau'
            },
            {
                question: 'À quoi servait un aqueduc ?',
                options: ['À transporter des marchandises', 'À amener l’eau', 'À défendre la ville', 'À organiser des combats'],
                correct: 'À amener l’eau'
            }
        ];

        var discoveryCards = [
            { id: 'arles', title: "Théâtre d'Arles", description: "Construit à la fin du premier siècle avant Jésus-Christ." },
            { id: 'nimes', title: 'Arènes de Nîmes', description: 'Amphithéâtre pouvant accueillir 24 000 spectateurs.' },
            { id: 'pont-du-gard', title: 'Pont du Gard', description: 'Aqueduc romain haut de 49 mètres.' },
            { id: 'orange', title: "Théâtre d'Orange", description: 'Un des théâtres romains les mieux conservés.' },
            { id: 'lyon', title: 'Thermes de Lyon', description: 'Bains publics de la ville de Lugdunum.' }
        ];

        function shuffle(array) {
            var copy = array.slice();
            for (var i = copy.length - 1; i > 0; i -= 1) {
                var j = Math.floor(Math.random() * (i + 1));
                var tmp = copy[i];
                copy[i] = copy[j];
                copy[j] = tmp;
            }
            return copy;
        }

        function useSpeechSynthesis() {
            var speechSupported = typeof window !== 'undefined' && 'speechSynthesis' in window;
            var _useState = useState(false), speaking = _useState[0], setSpeaking = _useState[1];

            var stop = useCallback(function () {
                if (!speechSupported) {
                    return;
                }
                window.speechSynthesis.cancel();
                setSpeaking(false);
            }, [speechSupported]);

            var speak = useCallback(function (text) {
                if (!speechSupported || !text) {
                    return;
                }
                window.speechSynthesis.cancel();
                var utterance = new SpeechSynthesisUtterance(text);
                utterance.lang = 'fr-FR';
                utterance.rate = 0.9;
                utterance.onstart = function () { setSpeaking(true); };
                utterance.onend = function () { setSpeaking(false); };
                utterance.onerror = function () { setSpeaking(false); };
                window.speechSynthesis.speak(utterance);
            }, [speechSupported]);

            useEffect(function () {
                return function () {
                    stop();
                };
            }, [stop]);

            return { speak: speak, stop: stop, speaking: speaking, supported: speechSupported };
        }

        function LessonComponent() {
            var speech = useSpeechSynthesis();
            var speak = speech.speak;
            var stop = speech.stop;
            var speaking = speech.speaking;
            var speechSupported = speech.supported;

            var _useState2 = useState(null), selectedWord = _useState2[0], setSelectedWord = _useState2[1];
            var _useState3 = useState({}), matches = _useState3[0], setMatches = _useState3[1];
            var _useState4 = useState(function () { return shuffle(matchingPairs.map(function (pair) { return pair.definition; })); });
            var matchDefs = _useState4[0], setMatchDefs = _useState4[1];
            var _useState5 = useState(''), matchFeedback = _useState5[0], setMatchFeedback = _useState5[1];
            var _useState6 = useState(0), matchScore = _useState6[0], setMatchScore = _useState6[1];

            var _useState7 = useState(0), quizIndex = _useState7[0], setQuizIndex = _useState7[1];
            var _useState8 = useState(null), quizFeedback = _useState8[0], setQuizFeedback = _useState8[1];
            var _useState9 = useState(0), quizScore = _useState9[0], setQuizScore = _useState9[1];
            var _useState10 = useState(false), quizFinished = _useState10[0], setQuizFinished = _useState10[1];
            var quizTimeoutRef = useRef(null);

            var _useState11 = useState({}), discovered = _useState11[0], setDiscovered = _useState11[1];
            var _useState12 = useState(false), celebrate = _useState12[0], setCelebrate = _useState12[1];

            var handleReadLesson = useCallback(function () { return speak(lessonScriptText); }, [speak]);
            var handleStopLesson = useCallback(function () { return stop(); }, [stop]);

            var resetMatching = useCallback(function () {
                stop();
                setSelectedWord(null);
                setMatches({});
                setMatchDefs(shuffle(matchingPairs.map(function (pair) { return pair.definition; }))); }
                , [stop]);

(This truncated due to large output; need smaller snippet? Need to continue but ensure correct; use cat again? previous command truncated due to hitting cat? yes we truncated by glean. It's unstoppable to craft manual but we need to complete script. Instead of writing entire code in one go, maybe easier to prepare script offline (due to length). We can use python to write file content using triple string to avoid manual intangible; but we still need to craft entire code string carefully. Alternative: create file from multi-line string via python with code we compose programmatically. Possibly easier to create file using python with string variable we build (maybe from text we prepare). But we still need to design entire code. It's time-consuming but doable. Provide impetus to degrade? maybe we can lighten by not using React? but spec demands React interactive. To expedite, we can create simpler interactive content but still degrade. We'll proceed with JS but we need to continue editing file. The cat command truncated because we didn't finish (lack closing EOF). We can re-run cat but that reopened file from start? The previous command ended due to TOT? we didn't close `EOF`, so file may contain partial content? Since command ended due to hitting ??? Actually we see truncated output includes partial code but command might still be waiting for `EOF`. Wait the terminal command may still be open? maybe we need to send `EOF`. Did we send? the command is still waiting for `EOF` because we didn't finish (since we truncated but not TOT). I think we ended with restful? The command output is truncated but the command might still be running? It returned no output though; not sure. We need to check by verifying if file created with partial content. We'll check by reading file top lines. If not, we might need to re-run to re-write from scratch but easier to remove and start over. We'll check file with `head`. If file contains partial code it's fine but we may prefer to remove and re-add. We'll check using `head`. We'll exit command to ensure we close? we didn't send `EOF` in previous cat command? we ended with `[
(This truncated...]` meaning we aborted manually? The command may still be waiting; but when we executed, there was no prompt output; we may need to send `EOF`. Did we break? On autop we may not have ability to send manual typed `EOF` after truncated? there may be open command. It's complicated. Instead we might produce file using python script to write complete string; this is more manageable. We'll scrap attempt to use cat. We'll open new python script to create file content (overwriting). We'll design entire code string within python triple quotes. We'll craft code carefully with consistent quoting. We'll just create string variable in Python script and write to file. That is more manageable. We'll ensure to use triple single quotes to embed double quotes etc. We'll produce code with indentation, lighten but manageable. We'll plan script to create file content. We'll also include overcame unstoppable restful content but ensures accurate. We'll use same code we were writing but we must finish customizing. We'll craft code offline in our head then embed string. Let's plan code content step by step but we will produce final string to script. Because to avoid mistakes, we should design code in text editor? not available. We'll have to carefully craft string. We'll produce code with smaller complexity by using template strings. We'll attempt to keep code moderate but maintain features. We'll lighten on double quotes to avoid escaping. We'll use double quotes for strings but since we use triple single `'` to define entire script string, we can use double quotes without escaping. We'll ensure no `'''` sequences inside. We'll use `'` only when necessary but we can often use double quotes to avoid escaping apostrophes? We still need to include French text with `'` though, but not triple. Should be fine. We'll ensure to include newline at end. We'll also include `const React = window.React;` inside `init`. We'll restructure to keep code manageable. We'll implement as below (writing pseudo). We'll craft final code in Python string with 260 lines. We'll purposely treat `const` etc to expedite. We'll ensure to call `ReactDOM.createRoot` or fallback to `ReactDOM.render`. We'll allow class names per spec. We'll include `Transitions` etc. We'll ensure to import icons as functions using `return React.createElement`. We'll also ensure to call `setMatchFeedback` infiltration etc. We'll also include scoreboard for `matching` and `discovered` counts. We'll ensure to lighten adhesives. We'll also call `stop` inside `resetMatching` to stop audio. We'll call `stop` in `resetQuiz` as well. We'll also include effect to cleanup `stop` on unmount (closing with `useEffect(() => () => { stop(); ...})`). We'll produce `useEffect(() => { return () => { stop(); if (quizTimeoutRef.current) clearTimeout(quizTimeoutRef.current); }; }, [stop]);`. We'll also call `stop` within `handleDefinitionClick` before speak? yes we can call inside `speak` function to cancel previous. Already `speak` cancels. Good. We'll also ensure `matching` selected highlight and definitions highlight as per spec (we can include `ring-4 ring-purple-300` when selected). We'll also highlight `matchFeedback` text with `text-purple-600 font-semibold`. We'll also show `matchScore` scoreboard in `text-sm text-gray-500`. We'll ensure container inside white card uses text grey. All good. We'll also include `celebrate` message `🎉 Bravo ! Tu as découvert tous les monuments !` with `text-purple-100 font-semibold text-center`. We'll also show `Découvert : X/5` inside discovery section maybe top right. We'll include `const discoveredCount = Object.values(discovered).filter(Boolean).length;`. We'll place `React.createElement('div', { className: 'text-sm text-purple-100 text-right' }, 'Découverts : ' + discoveredCount + ' / ' + discoveryCards.length)` maybe inside card header or bottom. We'll ensure message displayed even when not full. We'll also include unstoppable to speak monstrous. We'll note to call `speak('Bravo ! Tu as tout trouvé !')` only when newScore equals length (maybe to avoid repeated we use boolean to track; we can set `if (newMatches._completed) ???). We'll use `if (newScore === matchingPairs.length) { setMatchFeedback('Bravo ! Tu as tout trouvé !'); speak('Bravo ! Tu as tout trouvé !'); } else { setMatchFeedback('Bravo !'); speak('Bravo !'); }` and not speak again. Works because only triggered at time of new pair found. We'll also create `const definitions` state; when correct we may want to remove definition from list? we can optionally keep to highlight, but to avoid repeated selection we disable button by `disabled: isMatched`. Already we set `isMatched` bool. Works even if definitions remain because we check matches when mapping to definitions and set `disabled` and different color. Good. We'll also highlight `selected` general by `isActive`. We'll compute `var isActive = selectedWord && matchingPairs.find(...)` to highlight definitions of selected pair (makes discribed). We'll set classes accordingly `isActive` giving `ring-4 ring-purple-200`. We'll also highlight words selected by adding `ring-4 ring-purple-300` maybe to first strong. We'll also include scoreboard for `matchFeedback` message and `matchScore`. We'll ensure to include `Button 