@IsTest
private class YouthSummaryControllerTest {
    @TestSetup
    static void setup() {
        Account hh = new Account(Name = 'Test Household');
        insert hh;
        Contact youth = new Contact(FirstName = 'Test', LastName = 'Youth', AccountId = hh.Id, Role__c = 'Youth');
        Contact kid2 = new Contact(FirstName = 'Wait', LastName = 'Youth', AccountId = hh.Id, Role__c = 'Youth');
        Contact guardian = new Contact(FirstName = 'Test', LastName = 'Guardian', AccountId = hh.Id, Role__c = 'Guardian', Phone = '216-555-0000');
        Contact mentor = new Contact(
            FirstName = 'Test',
            LastName = 'Mentor',
            AccountId = hh.Id,
            Role__c = 'Mentor',
            Background_Check_Status__c = 'Cleared'
        );
        insert new List<Contact>{ youth, kid2, guardian, mentor };
        Program__c oto = new Program__c(Name = 'One-to-One Mentoring');
        Program__c sh = new Program__c(Name = 'Saturday Study Hall', Term_Start__c = Date.today().addDays(-60));
        insert new List<Program__c>{ oto, sh };
        insert new List<Program_Enrollment__c>{
            new Program_Enrollment__c(Youth__c = youth.Id, Program__c = oto.Id, Status__c = 'Active', Enrollment_Date__c = Date.today().addDays(-90)),
            new Program_Enrollment__c(Youth__c = kid2.Id, Program__c = oto.Id, Status__c = 'Waiting', Enrollment_Date__c = Date.today().addDays(-20))
        };
        Mentor_Match__c m = new Mentor_Match__c(Mentor__c = mentor.Id, Youth__c = youth.Id, Status__c = 'Active', Start_Date__c = Date.today().addDays(-90));
        insert m;
        insert new Mentoring_Meeting__c(Match__c = m.Id, Meeting_Date__c = Date.today().addDays(-30), Duration_Minutes__c = 60);
        insert new Study_Hall_Attendance__c(Youth__c = youth.Id, Attendance_Date__c = Date.today().addDays(-10));
    }

    @IsTest static void matchedYouthShowsMentorGuardianAndOverdueFlag() {
        Contact c = [SELECT Id FROM Contact WHERE FirstName = 'Test' AND LastName = 'Youth'];
        YouthSummaryController.Summary s = YouthSummaryController.getSummary(c.Id);
        System.assertEquals(true, s.isYouth);
        System.assertEquals(1, s.guardians.size());
        System.assertEquals('Test Mentor', s.mentorName);
        System.assertEquals(true, s.meetingOverdue);
        System.assertEquals(1, s.visits);
    }
    @IsTest static void waitingYouthShowsWaitingNotBlank() {
        Contact c = [SELECT Id FROM Contact WHERE FirstName = 'Wait'];
        YouthSummaryController.Summary s = YouthSummaryController.getSummary(c.Id);
        System.assertEquals(true, s.waiting);
        System.assertEquals(20, s.waitingDays);
        System.assertEquals(null, s.mentorName);
        System.assertEquals(false, s.meetingOverdue);
    }
    @IsTest static void nonYouthIsNotSummarised() {
        Contact c = [SELECT Id FROM Contact WHERE LastName = 'Guardian'];
        System.assertEquals(false, YouthSummaryController.getSummary(c.Id).isYouth);
    }
}
