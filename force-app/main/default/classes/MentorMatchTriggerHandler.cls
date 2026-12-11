public class MentorMatchTriggerHandler {
    private static final String ACTIVE = 'Active';
    private static final String MENTORING_PROGRAM = 'One-to-One Mentoring';
    private static final Set<String> ELIGIBLE_ENROLLMENT_STATUSES = new Set<String>{ 'Active', 'Waiting' };
    private static final Integer MAX_ACTIVE_MATCHES = 2;

    // Test-only switch: lets tests create pre-existing data that the rules would now refuse.
    @TestVisible private static Boolean skipValidation = false;

    // Called by the trigger. On update, a match is only re-checked when it becomes Active
    // or its mentor/youth changes, so editing existing data (e.g. a mentor already over
    // the limit) is not blocked.
    public static void validateActiveMatches(List<Mentor_Match__c> matches, Map<Id, Mentor_Match__c> oldMap) {
        if (skipValidation) {
            return;
        }
        List<Mentor_Match__c> toCheck = new List<Mentor_Match__c>();
        for (Mentor_Match__c matchRecord : matches) {
            if (matchRecord.Status__c != ACTIVE) {
                continue;
            }
            Mentor_Match__c oldMatch = (oldMap == null) ? null : oldMap.get(matchRecord.Id);
            if (oldMatch == null
                || oldMatch.Status__c != ACTIVE
                || oldMatch.Mentor__c != matchRecord.Mentor__c
                || oldMatch.Youth__c != matchRecord.Youth__c) {
                toCheck.add(matchRecord);
            }
        }
        if (!toCheck.isEmpty()) {
            validateActiveMatches(toCheck);
        }
    }

    public static void validateActiveMatches(List<Mentor_Match__c> matches) {
        Set<Id> mentorIds = new Set<Id>();
        Set<Id> youthIds = new Set<Id>();
        Set<Id> submittedIds = new Set<Id>();
        Map<Id, Integer> candidateCountsByMentor = new Map<Id, Integer>();
        Map<String, Integer> candidateCountsByPair = new Map<String, Integer>();

        for (Mentor_Match__c matchRecord : matches) {
            if (matchRecord.Status__c != ACTIVE) {
                continue;
            }
            if (matchRecord.Mentor__c != null) {
                mentorIds.add(matchRecord.Mentor__c);
                Integer countForMentor = candidateCountsByMentor.containsKey(matchRecord.Mentor__c)
                    ? candidateCountsByMentor.get(matchRecord.Mentor__c)
                    : 0;
                candidateCountsByMentor.put(matchRecord.Mentor__c, countForMentor + 1);
            }
            if (matchRecord.Youth__c != null) {
                youthIds.add(matchRecord.Youth__c);
            }
            if (matchRecord.Id != null) {
                submittedIds.add(matchRecord.Id);
            }
            if (matchRecord.Mentor__c != null && matchRecord.Youth__c != null) {
                String key = pairKey(matchRecord.Mentor__c, matchRecord.Youth__c);
                Integer countForPair = candidateCountsByPair.containsKey(key)
                    ? candidateCountsByPair.get(key)
                    : 0;
                candidateCountsByPair.put(key, countForPair + 1);
            }
        }

        if (mentorIds.isEmpty()) {
            addMissingRelationshipErrors(matches);
            return;
        }

        Map<Id, Contact> mentorsById = new Map<Id, Contact>([
            SELECT Id, Background_Check_Status__c
            FROM Contact
            WHERE Id IN :mentorIds
        ]);

        Map<Id, Integer> existingCountsByMentor = new Map<Id, Integer>();
        for (AggregateResult result : [
            SELECT Mentor__c mentorId, COUNT(Id) activeCount
            FROM Mentor_Match__c
            WHERE Mentor__c IN :mentorIds AND Status__c = :ACTIVE AND Id NOT IN :submittedIds
            GROUP BY Mentor__c
        ]) {
            existingCountsByMentor.put((Id) result.get('mentorId'), (Integer) result.get('activeCount'));
        }

        Set<String> existingPairs = new Set<String>();
        Set<Id> enrolledYouthIds = new Set<Id>();
        if (!youthIds.isEmpty()) {
            for (Mentor_Match__c existingMatch : [
                SELECT Mentor__c, Youth__c
                FROM Mentor_Match__c
                WHERE Mentor__c IN :mentorIds AND Youth__c IN :youthIds
                    AND Status__c = :ACTIVE AND Id NOT IN :submittedIds
            ]) {
                existingPairs.add(pairKey(existingMatch.Mentor__c, existingMatch.Youth__c));
            }
            for (Program_Enrollment__c enrollment : [
                SELECT Youth__c
                FROM Program_Enrollment__c
                WHERE Youth__c IN :youthIds
                    AND Program__r.Name = :MENTORING_PROGRAM
                    AND Status__c IN :ELIGIBLE_ENROLLMENT_STATUSES
            ]) {
                enrolledYouthIds.add(enrollment.Youth__c);
            }
        }

        for (Mentor_Match__c matchRecord : matches) {
            if (matchRecord.Status__c != ACTIVE) {
                continue;
            }

            // Rule 0: both people are required.
            if (matchRecord.Mentor__c == null || matchRecord.Youth__c == null) {
                matchRecord.addError('An active match requires both a mentor and a youth.');
                continue;
            }

            // Rule 1 (checked first): no duplicate active mentor + youth match.
            String key = pairKey(matchRecord.Mentor__c, matchRecord.Youth__c);
            if (existingPairs.contains(key) || candidateCountsByPair.get(key) > 1) {
                matchRecord.addError('This mentor already has an active match with this youth.');
                continue;
            }

            // Rule 2: mentor background check must be Cleared.
            Contact mentor = mentorsById.get(matchRecord.Mentor__c);
            if (mentor == null || mentor.Background_Check_Status__c != 'Cleared') {
                matchRecord.addError('The mentor must have a Cleared background check before an active match.');
            }

            // Rule 3: at most 2 active matches per mentor.
            Integer existingCount = existingCountsByMentor.containsKey(matchRecord.Mentor__c)
                ? existingCountsByMentor.get(matchRecord.Mentor__c)
                : 0;
            Integer candidateCount = candidateCountsByMentor.get(matchRecord.Mentor__c);
            if (existingCount + candidateCount > MAX_ACTIVE_MATCHES) {
                matchRecord.addError('This mentor already has ' + existingCount
                    + ' active matches. A mentor may have at most ' + MAX_ACTIVE_MATCHES + '.');
            }

            // Rule 4: youth must be enrolled (Active or Waiting) in One-to-One Mentoring.
            if (!enrolledYouthIds.contains(matchRecord.Youth__c)) {
                matchRecord.addError('The youth must have an Active or Waiting One-to-One Mentoring enrollment.');
            }
        }
    }

    private static void addMissingRelationshipErrors(List<Mentor_Match__c> matches) {
        for (Mentor_Match__c matchRecord : matches) {
            if (matchRecord.Status__c == ACTIVE
                && (matchRecord.Mentor__c == null || matchRecord.Youth__c == null)) {
                matchRecord.addError('An active match requires both a mentor and a youth.');
            }
        }
    }

    private static String pairKey(Id mentorId, Id youthId) {
        return String.valueOf(mentorId) + ':' + String.valueOf(youthId);
    }
}