/*
   STUDENT ACADEMIC ADVISORY SYSTEM
   SWI-Prolog expert system demonstrating:
   - facts and production rules
   - forward-style derivation
   - backward chaining through normal Prolog queries
   - automated recommendation generation
   - explanation of conclusions

   All example student data is fictional.
*/

:- module(student_advisor,
          [ student/1,
            attendance/2,
            internal_marks/2,
            assignment/2,
            difficulty/2,
            previous_performance/2,
            study_habits/2,
            academic_risk/1,
            engagement_risk/1,
            needs/2,
            derive/2,
            recommend/2,
            recommendation/2,
            why/3,
            explain/2,
            forward_consequences/2,
            run_demo/0
          ]).

/* ------------------------------------------------------------------
   FACTS: STUDENT RECORDS
   ------------------------------------------------------------------ */

student(ana).
attendance(ana, low).
internal_marks(ana, low).
assignment(ana, incomplete).
difficulty(ana, none).
previous_performance(ana, declining).
study_habits(ana, inconsistent).

student(bo).
attendance(bo, adequate).
internal_marks(bo, medium).
assignment(bo, incomplete).
difficulty(bo, none).
previous_performance(bo, stable).
study_habits(bo, inconsistent).

student(cy).
attendance(cy, adequate).
internal_marks(cy, high).
assignment(cy, complete).
difficulty(cy, persistent).
previous_performance(cy, stable).
study_habits(cy, consistent).

student(dee).
attendance(dee, adequate).
internal_marks(dee, medium).
assignment(dee, complete).
difficulty(dee, none).
previous_performance(dee, stable).
study_habits(dee, consistent).

/* ------------------------------------------------------------------
   DERIVED STATES
   ------------------------------------------------------------------ */

% Academic risk is derived from weak marks and a declining prior trend.
academic_risk(Student) :-
    internal_marks(Student, low),
    previous_performance(Student, declining).

% Engagement risk is derived from low attendance or incomplete work.
engagement_risk(Student) :-
    attendance(Student, low).

gagement_risk(Student) :-
    assignment(Student, incomplete).

/* ------------------------------------------------------------------
   PRODUCTION RULES / INTERVENTIONS
   ------------------------------------------------------------------ */

% Rule 1: attendance intervention.
needs(Student, attendance_counselling) :-
    attendance(Student, low).

% Rule 2: subject tutoring for weak marks plus an additional signal.
needs(Student, subject_tutoring) :-
    internal_marks(Student, low),
    ( assignment(Student, incomplete)
    ; previous_performance(Student, declining)
    ).

% Rule 3: planning support for incomplete work where attendance is adequate.
needs(Student, assignment_planning) :-
    assignment(Student, incomplete),
    attendance(Student, adequate).

% Rule 4: study-skills support for inconsistent habits and decline.
needs(Student, study_skills_support) :-
    study_habits(Student, inconsistent),
    previous_performance(Student, declining).

% Rule 5: referral when a persistent learning-support need is recorded.
needs(Student, learning_support_referral) :-
    difficulty(Student, persistent).

% Rule 6: a monitoring review for a stable student with moderate results.
needs(Student, progress_review) :-
    internal_marks(Student, medium),
    attendance(Student, adequate),
    previous_performance(Student, stable).

/* ------------------------------------------------------------------
   RECOMMENDATION INTERFACE
   ------------------------------------------------------------------ */

% Normal Prolog query interface. This demonstrates backward chaining:
% Prolog starts with the goal and searches for facts/rules that prove it.
recommend(Student, Intervention) :-
    needs(Student, Intervention).

% Safe fallback if the student exists but no intervention rule succeeds.
recommendation(Student, review_required) :-
    student(Student),
    \+ needs(Student, _).

recommendation(Student, Intervention) :-
    needs(Student, Intervention).

/* ------------------------------------------------------------------
   EXPLANATION SUPPORT
   ------------------------------------------------------------------ */

why(Student, attendance_counselling,
    [attendance(Student, low)]) :-
    attendance(Student, low).

why(Student, subject_tutoring,
    [internal_marks(Student, low), assignment(Student, incomplete)]) :-
    internal_marks(Student, low),
    assignment(Student, incomplete).

why(Student, subject_tutoring,
    [internal_marks(Student, low), previous_performance(Student, declining)]) :-
    internal_marks(Student, low),
    previous_performance(Student, declining).

why(Student, assignment_planning,
    [assignment(Student, incomplete), attendance(Student, adequate)]) :-
    assignment(Student, incomplete),
    attendance(Student, adequate).

why(Student, study_skills_support,
    [study_habits(Student, inconsistent),
     previous_performance(Student, declining)]) :-
    study_habits(Student, inconsistent),
    previous_performance(Student, declining).

why(Student, learning_support_referral,
    [difficulty(Student, persistent)]) :-
    difficulty(Student, persistent).

why(Student, progress_review,
    [internal_marks(Student, medium),
     attendance(Student, adequate),
     previous_performance(Student, stable)]) :-
    internal_marks(Student, medium),
    attendance(Student, adequate),
    previous_performance(Student, stable).

explain(Student, Intervention) :-
    recommendation(Student, Intervention),
    why(Student, Intervention, Evidence),
    format('Student: ~w~nRecommendation: ~w~nEvidence: ~w~n',
           [Student, Intervention, Evidence]).

/* ------------------------------------------------------------------
   FORWARD-STYLE DERIVATION
   ------------------------------------------------------------------

   Normal Prolog queries use backward chaining. The predicates below
   make the forward-style demonstration explicit by collecting all
   consequences that can be derived from the current facts.
*/

forward_consequences(Student, Consequences) :-
    findall(Conclusion,
            derive(Student, Conclusion),
            Raw),
    sort(Raw, Consequences).

% Intermediate/derived conclusions.
derive(Student, attendance_support) :-
    attendance(Student, low).

derive(Student, academic_risk_state) :-
    academic_risk(Student).

derive(Student, engagement_risk_state) :-
    engagement_risk(Student).

derive(Student, subject_support) :-
    internal_marks(Student, low),
    assignment(Student, incomplete).

derive(Student, assignment_support) :-
    assignment(Student, incomplete).

derive(Student, learning_support_state) :-
    difficulty(Student, persistent).

derive(Student, intervention(Intervention)) :-
    needs(Student, Intervention).

/* ------------------------------------------------------------------
   DEMONSTRATION PREDICATE
   ------------------------------------------------------------------ */

run_demo :-
    format('~n--- STUDENT ACADEMIC ADVISORY SYSTEM ---~n~n', []),
    format('Backward-chaining query for ana:~n', []),
    findall(Intervention,
            recommend(ana, Intervention),
            AnaRecommendations),
    format('Recommendations = ~w~n~n', [AnaRecommendations]),

    format('Forward-style consequences for ana:~n', []),
    forward_consequences(ana, AnaConsequences),
    format('Consequences = ~w~n~n', [AnaConsequences]),

    format('Explanation for ana:~n', []),
    explain(ana, attendance_counselling),
    nl,

    format('Recommendations for bo:~n', []),
    findall(Intervention,
            recommendation(bo, Intervention),
            BoRecommendations),
    format('Recommendations = ~w~n~n', [BoRecommendations]),

    format('Learning-support explanation for cy:~n', []),
    explain(cy, learning_support_referral),
    nl.

/* ------------------------------------------------------------------
   SAMPLE QUERIES
   ------------------------------------------------------------------

   ?- recommend(ana, Intervention).
   ?- findall(I, recommend(ana, I), List).
   ?- forward_consequences(ana, Consequences).
   ?- explain(ana, subject_tutoring).
   ?- recommendation(bo, Intervention).
   ?- trace, recommend(ana, subject_tutoring), notrace.
   ?- run_demo.

   Note: A failed query means that the current facts and rules do not
   prove the goal. It is not a real-world diagnosis or final decision.
*/
