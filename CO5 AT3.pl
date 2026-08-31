% healthcare_diagnosis.pl
% Educational knowledge base only; not a clinical diagnostic tool.

symptom(fever).
symptom(cough).
symptom(fatigue).
symptom(breathing_difficulty).
symptom(body_pain).
symptom(sore_throat).
symptom(runny_nose).

% Example patient observations
has_symptom(alex, fever).
has_symptom(alex, cough).
has_symptom(alex, fatigue).
has_symptom(alex, breathing_difficulty).
has_symptom(alex, body_pain).
has_symptom(ben, fever).
has_symptom(ben, cough).
has_symptom(ben, sore_throat).
has_symptom(ben, runny_nose).
has_symptom(chris, cough).
has_symptom(chris, breathing_difficulty).
has_symptom(chris, fatigue).

% Rules return possible patterns, not definitive diagnoses.
possible_pneumonia(P) :- has_symptom(P, fever), has_symptom(P, cough), has_symptom(P, breathing_difficulty).
possible_influenza(P) :- has_symptom(P, fever), has_symptom(P, body_pain), has_symptom(P, fatigue).
possible_covid_like_illness(P) :- has_symptom(P, fever), has_symptom(P, cough), has_symptom(P, fatigue).
possible_common_cold(P) :- has_symptom(P, cough), has_symptom(P, sore_throat), has_symptom(P, runny_nose).
respiratory_risk(P) :- has_symptom(P, breathing_difficulty).
possible_condition(P, pneumonia) :- possible_pneumonia(P).
possible_condition(P, influenza) :- possible_influenza(P).
possible_condition(P, covid_like_illness) :- possible_covid_like_illness(P).
possible_condition(P, common_cold) :- possible_common_cold(P).

% Example queries:
% ?- possible_condition(alex, D).
% D = pneumonia ; D = covid_like_illness.
% ?- respiratory_risk(chris).
% true.
% ?- possible_condition(ben, D).
% D = common_cold.
