trigger MentorMatchTrigger on Mentor_Match__c (before insert, before update) {
    MentorMatchTriggerHandler.validateActiveMatches(Trigger.new, Trigger.oldMap);
}