public class MentorMatchTriggerHandler {
    private static final String ACTIVE = 'Active';
    private static final String MENTORING_PROGRAM = 'One-to-One Mentoring';
    private static final Set<String> ELIGIBLE_ENROLLMENT_STATUSES = new Set<String>{ 'Active', 'Waiting' };
    private static final Integer MAX_ACTIVE_MATCHES = 2;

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
        if (!youthIds.isEmpty()) {
            for (Mentor_Match__c existingMatch : [
                SELECT Mentor__c, Youth__c
                FROM Mentor_Match__c
                WHERE Mentor__c IN :mentorIds AND Youth__c IN :youthIds
                    AND Status__c = :ACTIVE AND Id NOT IN :submittedIds
            ]) {
                existingPairs.add(pairKey(existingMatch.Mentor__c, existingMatch.Youth__c));
            }
        }

        Set<Id> enrolledYouthIds = new Set<Id>();
        if (!youthIds.isEmpty()) {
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
            List<String> errors = new List<String>();
            if (matchRecord.Mentor__c == null || matchRecord.Youth__c == null) {
                errors.add('An active match requires both a mentor and a youth.');
            }
            Contact mentor = mentorsById.get(matchRecord.Mentor__c);
            if (mentor == null || mentor.Background_Check_Status__c != 'Cleared') {
                errors.add('The mentor must have a cleared background check for an active match.');
            }
            if (matchRecord.Mentor__c != null) {
                Integer existingCount = existingCountsByMentor.containsKey(matchRecord.Mentor__c)
                    ? existingCountsByMentor.get(matchRecord.Mentor__c)
                    : 0;
                Integer candidateCount = candidateCountsByMentor.get(matchRecord.Mentor__c);
                if (existingCount + candidateCount - 1 >= MAX_ACTIVE_MATCHES) {
                    errors.add('A mentor may have at most 2 active matches.');
                }
            }
            if (matchRecord.Mentor__c != null && matchRecord.Youth__c != null) {
                String key = pairKey(matchRecord.Mentor__c, matchRecord.Youth__c);
                if (existingPairs.contains(key) || candidateCountsByPair.get(key) > 1) {
                    errors.add('This mentor already has an active match with this youth.');
                }
            }
            if (matchRecord.Youth__c == null || !enrolledYouthIds.contains(matchRecord.Youth__c)) {
                errors.add('The youth must have an Active or Waiting One-to-One Mentoring enrollment.');
            }
            if (!errors.isEmpty()) {
                matchRecord.addError(String.join(errors, ' '));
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
