/*
   E-COMMERCE RULE-BASED RECOMMENDATION EXPERT SYSTEM
   Platform: SWI-Prolog

   This program recommends products using:
     - Customer preferences
     - Purchase history
     - Budget
     - Product category and features
     - Previous interactions

   Every recommendation can also return an explanation trace.

   Load in SWI-Prolog with:
       ?- [ecommerce_rule_recommender].

   Example queries are included at the end of this file.
*/

:- use_module(library(lists)).
:- use_module(library(plunit)).

/* ================================================================
   1. CUSTOMER KNOWLEDGE BASE
   ================================================================ */

customer(c001, 'Asha').
customer(c002, 'Ben').
customer(c003, 'Carla').
customer(c004, 'Daniel').
customer(c005, 'Elena').

% budget(Customer, BudgetBand).
budget(c001, medium).
budget(c002, high).
budget(c003, low).
budget(c004, medium).
budget(c005, high).

% likes_category(Customer, Category).
likes_category(c001, audio).
likes_category(c002, computing).
likes_category(c003, home).
likes_category(c004, audio).
likes_category(c005, photography).

% likes_feature(Customer, Feature).
likes_feature(c001, noise_cancelling).
likes_feature(c001, wireless).
likes_feature(c002, mechanical_keyboard).
likes_feature(c002, ergonomic).
likes_feature(c003, energy_efficient).
likes_feature(c004, bluetooth).
likes_feature(c005, mirrorless).
likes_feature(c005, waterproof).

/* ================================================================
   2. PRODUCT CATALOGUE
   ================================================================

   product(ProductId, ProductName, Category, Price, FeatureList).
*/

product(hp_101,
        'QuietSound Headphones',
        audio,
        149,
        [wireless, noise_cancelling, bluetooth]).

product(spk_205,
        'HomeWave Smart Speaker',
        audio,
        89,
        [wireless, bluetooth, smart_home]).

product(kb_310,
        'ProType Mechanical Keyboard',
        computing,
        129,
        [mechanical_keyboard, ergonomic, wired]).

product(ch_410,
        'WorkFit Ergonomic Chair',
        computing,
        249,
        [ergonomic, adjustable, lumbar_support]).

product(lamp_505,
        'EcoGlow Smart Lamp',
        home,
        45,
        [energy_efficient, smart_home, led]).

product(vac_520,
        'CleanBot Robot Vacuum',
        home,
        199,
        [energy_efficient, smart_home, automated]).

product(cam_301,
        'VisionPro Mirrorless Camera',
        photography,
        799,
        [mirrorless, waterproof, interchangeable_lens]).

product(bag_601,
        'TrailSafe Camera Backpack',
        photography,
        119,
        [waterproof, camera_protection, travel]).

product(tripod_602,
        'SteadyShot Travel Tripod',
        photography,
        79,
        [lightweight, travel, adjustable]).

/* Product availability. Products not listed here are treated as unavailable. */
in_stock(hp_101).
in_stock(spk_205).
in_stock(kb_310).
in_stock(ch_410).
in_stock(lamp_505).
in_stock(vac_520).
in_stock(cam_301).
in_stock(bag_601).
in_stock(tripod_602).

/* ================================================================
   3. PURCHASE HISTORY AND INTERACTIONS
   ================================================================ */

% purchased(Customer, ProductId).
purchased(c001, phone_p1).
purchased(c002, laptop_200).
purchased(c004, phone_p1).
purchased(c005, cam_301).

% complements(PreviouslyPurchasedProduct, RecommendedProduct).
complements(phone_p1, spk_205).
complements(phone_p1, hp_101).
complements(laptop_200, kb_310).
complements(laptop_200, ch_410).
complements(cam_301, bag_601).
complements(cam_301, tripod_602).

% interacted(Customer, ProductId, Action).
interacted(c001, hp_101, viewed).
interacted(c001, spk_205, searched).
interacted(c002, kb_310, wishlist).
interacted(c003, lamp_505, viewed).
interacted(c004, hp_101, cart).
interacted(c005, bag_601, viewed).
interacted(c005, tripod_602, searched).

/* ================================================================
   4. BUDGET RULES
   ================================================================

   The budget bands are illustrative business policies.
*/

price_within_budget(ProductId, low) :-
    product(ProductId, _, _, Price, _),
    Price =< 50.

price_within_budget(ProductId, medium) :-
    product(ProductId, _, _, Price, _),
    Price =< 200.

price_within_budget(ProductId, high) :-
    product(ProductId, _, _, _, _).

budget_fit(CustomerId, ProductId) :-
    budget(CustomerId, BudgetBand),
    price_within_budget(ProductId, BudgetBand).

/* ================================================================
   5. RELEVANCE RULES
   ================================================================ */

% Product belongs to a category preferred by the customer.
category_match(CustomerId, ProductId) :-
    likes_category(CustomerId, Category),
    product(ProductId, _, Category, _, _).

% Product contains a feature preferred by the customer.
feature_match(CustomerId, ProductId) :-
    likes_feature(CustomerId, Feature),
    product(ProductId, _, _, _, Features),
    member(Feature, Features).

% Product complements something previously purchased.
history_signal(CustomerId, ProductId) :-
    purchased(CustomerId, PurchasedProduct),
    complements(PurchasedProduct, ProductId).

% Product was interacted with previously.
interaction_signal(CustomerId, ProductId) :-
    interacted(CustomerId, ProductId, _).

/* ================================================================
   6. ELIGIBILITY AND RECOMMENDATION RULES
   ================================================================

   Hard constraints:
     1. Customer must exist.
     2. Product must exist.
     3. Product must be in stock.
     4. Product must fit the customer's budget.
     5. Product must not have already been purchased.

   At least one relevance signal must also be satisfied.
*/

eligible_product(CustomerId, ProductId) :-
    customer(CustomerId, _),
    product(ProductId, _, _, _, _),
    in_stock(ProductId),
    budget_fit(CustomerId, ProductId),
    \+ purchased(CustomerId, ProductId).

relevance_signal(CustomerId, ProductId) :-
    category_match(CustomerId, ProductId).

relevance_signal(CustomerId, ProductId) :-
    feature_match(CustomerId, ProductId).

relevance_signal(CustomerId, ProductId) :-
    history_signal(CustomerId, ProductId).

relevance_signal(CustomerId, ProductId) :-
    interaction_signal(CustomerId, ProductId).

recommend(CustomerId, ProductId) :-
    eligible_product(CustomerId, ProductId),
    relevance_signal(CustomerId, ProductId).

/* ================================================================
   7. EXPLANATION RULES
   ================================================================

   Each reason is represented as a symbolic term. findall/3 collects
   all successful proof paths, and sort/2 removes duplicates.
*/

reason(CustomerId, ProductId, budget_fit) :-
    budget_fit(CustomerId, ProductId).

reason(CustomerId, ProductId, category_preference) :-
    category_match(CustomerId, ProductId).

reason(CustomerId, ProductId, feature_preference) :-
    feature_match(CustomerId, ProductId).

reason(CustomerId, ProductId, purchase_complement) :-
    history_signal(CustomerId, ProductId).

reason(CustomerId, ProductId, previous_interaction) :-
    interaction_signal(CustomerId, ProductId).

recommendation_reasons(CustomerId, ProductId, Reasons) :-
    recommend(CustomerId, ProductId),
    findall(Reason,
            reason(CustomerId, ProductId, Reason),
            RawReasons),
    sort(RawReasons, Reasons).

recommendation(CustomerId, ProductId, Name, Reasons) :-
    product(ProductId, Name, _, _, _),
    recommendation_reasons(CustomerId, ProductId, Reasons).

/* Convert symbolic reasons into readable English text. */
reason_text(budget_fit,
            'the product fits within the customer budget').
reason_text(category_preference,
            'the product matches the preferred category').
reason_text(feature_preference,
            'the product contains a preferred feature').
reason_text(purchase_complement,
            'the product complements a previous purchase').
reason_text(previous_interaction,
            'the customer previously interacted with the product').

reasons_to_text([], '').
reasons_to_text([Reason|Rest], Text) :-
    reason_text(Reason, FirstText),
    reasons_to_text(Rest, RestText),
    join_reason_text(FirstText, RestText, Text).

join_reason_text(First, '', First) :- !.
join_reason_text(First, Rest, Text) :-
    format(string(Text), '~w; ~w', [First, Rest]).

explain(CustomerId, ProductId, Sentence) :-
    recommendation(CustomerId, ProductId, Name, Reasons),
    reasons_to_text(Reasons, ReasonText),
    format(string(Sentence),
           '~w was recommended because ~w.',
           [Name, ReasonText]).

/* ================================================================
   8. RECOMMENDATION LISTS AND SIMPLE RANKING
   ================================================================

   Score interpretation:
     +1 category match
     +1 feature match
     +1 purchase complement
     +1 previous interaction
     +1 budget fit

   The score is deterministic and intended for demonstration.
*/

recommendation_score(CustomerId, ProductId, Score) :-
    recommendation_reasons(CustomerId, ProductId, Reasons),
    length(Reasons, Score).

scored_recommendation(CustomerId, Score-ProductId-Name-Reasons) :-
    recommendation(CustomerId, ProductId, Name, Reasons),
    recommendation_score(CustomerId, ProductId, Score).

all_recommendations(CustomerId, Recommendations) :-
    findall(Score-ProductId-Name-Reasons,
            scored_recommendation(CustomerId,
                                  Score-ProductId-Name-Reasons),
            Unsorted),
    sort(1, @>=, Unsorted, Recommendations).

print_recommendations(CustomerId) :-
    customer(CustomerId, CustomerName),
    format('~nRecommendations for ~w (~w):~n',
           [CustomerName, CustomerId]),
    all_recommendations(CustomerId, Recommendations),
    print_recommendation_rows(CustomerId, Recommendations).

print_recommendation_rows(_, []).
print_recommendation_rows(CustomerId,
                          [Score-ProductId-Name-Reasons|Rest]) :-
    format('~n- ~w (~w)~n', [Name, ProductId]),
    format('  Score: ~w~n', [Score]),
    format('  Reasons: ~w~n', [Reasons]),
    explain(CustomerId, ProductId, Explanation),
    format('  Explanation: ~w~n', [Explanation]),
    print_recommendation_rows(CustomerId, Rest).

/* ================================================================
   9. FORWARD-CHAINING DEMONSTRATION
   ================================================================

   A forward-chaining engine starts with facts and repeatedly adds
   derived facts. This demonstrator uses a finite set of terms.
*/

initial_fact(CustomerId, customer_exists(CustomerId)) :-
    customer(CustomerId, _).

initial_fact(CustomerId, budget_known(CustomerId, BudgetBand)) :-
    budget(CustomerId, BudgetBand).

initial_fact(CustomerId, category_preference(CustomerId, Category)) :-
    likes_category(CustomerId, Category).

initial_fact(CustomerId, feature_preference(CustomerId, Feature)) :-
    likes_feature(CustomerId, Feature).

initial_fact(CustomerId, product_available(ProductId)) :-
    product(ProductId, _, _, _, _),
    in_stock(ProductId).

forward_rule(Facts, CustomerId, ProductId, budget_ok(ProductId)) :-
    member(budget_known(CustomerId, BudgetBand), Facts),
    member(product_available(ProductId), Facts),
    price_within_budget(ProductId, BudgetBand).

forward_rule(Facts, CustomerId, ProductId, category_ok(ProductId)) :-
    member(category_preference(CustomerId, Category), Facts),
    product(ProductId, _, Category, _, _).

forward_rule(Facts, CustomerId, ProductId, feature_ok(ProductId)) :-
    member(feature_preference(CustomerId, Feature), Facts),
    product(ProductId, _, _, _, Features),
    member(Feature, Features).

forward_rule(Facts, CustomerId, ProductId, history_ok(ProductId)) :-
    purchased(CustomerId, PurchasedProduct),
    complements(PurchasedProduct, ProductId).

forward_rule(Facts, CustomerId, ProductId, interaction_ok(ProductId)) :-
    interacted(CustomerId, ProductId, _),
    member(product_available(ProductId), Facts).

forward_chain(CustomerId, FinalFacts, Trace) :-
    findall(Fact, initial_fact(CustomerId, Fact), InitialFacts),
    forward_closure(InitialFacts, CustomerId, FinalFacts, [], Trace).

forward_closure(Facts, _, Facts, Trace, Trace) :-
    \+ (forward_rule(Facts, CustomerId, ProductId, NewFact),
        CustomerId \= none,
        \+ member(NewFact, Facts)),
    !.
forward_closure(Facts, CustomerId, FinalFacts, Trace, FinalTrace) :-
    forward_rule(Facts, CustomerId, ProductId, NewFact),
    \+ member(NewFact, Facts),
    forward_closure([NewFact|Facts], CustomerId, FinalFacts,
                    [fired(NewFact, ProductId)|Trace], FinalTrace).

/* A simpler, query-friendly forward-chaining report. */
forward_recommendation(CustomerId, ProductId) :-
    forward_chain(CustomerId, Facts, _),
    member(budget_ok(ProductId), Facts),
    ( member(category_ok(ProductId), Facts)
    ; member(feature_ok(ProductId), Facts)
    ; member(history_ok(ProductId), Facts)
    ; member(interaction_ok(ProductId), Facts)
    ).

/* ================================================================
   10. BACKWARD-CHAINING DEMONSTRATION
   ================================================================

   Prolog's normal execution of recommend/2 is backward chaining:
   it begins with a goal and recursively proves subgoals.
*/

backward_proof(CustomerId, ProductId, Proof) :-
    eligible_product(CustomerId, ProductId),
    backward_signal_proof(CustomerId, ProductId, SignalProof),
    Proof = [eligible_product(CustomerId, ProductId)|SignalProof].

backward_signal_proof(CustomerId, ProductId,
                      [category_match(CustomerId, ProductId)]) :-
    category_match(CustomerId, ProductId), !.
backward_signal_proof(CustomerId, ProductId,
                      [feature_match(CustomerId, ProductId)]) :-
    feature_match(CustomerId, ProductId), !.
backward_signal_proof(CustomerId, ProductId,
                      [history_signal(CustomerId, ProductId)]) :-
    history_signal(CustomerId, ProductId), !.
backward_signal_proof(CustomerId, ProductId,
                      [interaction_signal(CustomerId, ProductId)]) :-
    interaction_signal(CustomerId, ProductId).

/* ================================================================
   11. TEST CASES
   ================================================================ */

:- begin_tests(recommendation_system).

test(tc01_audio_preference) :-
    recommend(c001, hp_101).

test(tc02_purchase_complement) :-
    history_signal(c001, spk_205),
    recommend(c001, spk_205).

test(tc03_interaction_reason) :-
    interaction_signal(c003, lamp_505),
    recommend(c003, lamp_505).

test(tc04_low_budget_rejection, [fail]) :-
    recommend(c003, hp_101).

test(tc05_duplicate_purchase_rejection, [fail]) :-
    recommend(c005, cam_301).

test(tc06_explanation_exists) :-
    explain(c001, hp_101, Sentence),
    sub_string(Sentence, _, _, _, 'recommended').

test(tc07_forward_and_backward_agree) :-
    forward_recommendation(c001, hp_101),
    backward_proof(c001, hp_101, Proof),
    Proof \= [].

:- end_tests(recommendation_system).

/* ================================================================
   12. SAMPLE QUERIES
   ================================================================

   List all recommendations:
       ?- all_recommendations(c001, Results).

   Print readable recommendations:
       ?- print_recommendations(c001).

   Ask for one recommendation:
       ?- recommend(c001, Product).

   Ask for an explanation:
       ?- explain(c001, hp_101, Why).

   Show the reasons:
       ?- recommendation_reasons(c001, hp_101, Reasons).

   Demonstrate forward chaining:
       ?- forward_chain(c001, Facts, Trace).
       ?- forward_recommendation(c001, Product).

   Demonstrate backward chaining:
       ?- backward_proof(c001, hp_101, Proof).

   Run all tests:
       ?- run_tests.
*/
