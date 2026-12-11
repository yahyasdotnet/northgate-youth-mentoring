@IsTest
private class MentorMatchTriggerHandlerTest {
    @TestSetup
    static void setup() {
        Account household = new Account(Name = 'Test Household');
        insert household;

        Contact clearedMentor = new Contact(
            FirstName = 'Cleared',
            LastName = 'Mentor',
            AccountId = household.Id,
            Role__c = 'Mentor',
            Background_Check_Status__c = 'Cleared'
        );
        Contact freshMentor = new Contact(
            FirstName = 'Fresh',
            LastName = 'Mentor',
            AccountId = household.Id,
            Role__c = 'Mentor',
            Background_Check_Status__c = 'Cleared'
        );
        Contact pendingMentor = new Contact(
            FirstName = 'Pending',
            LastName = 'Mentor',
            AccountId = household.Id,
            Role__c = 'Mentor',
            Background_Check_Status__c = 'Pending'
        );
        Contact activeYouth = new Contact(
            FirstName = 'Active',
            LastName = 'Youth',
            AccountId = household.Id,
            Role__c = 'Youth'
        );
        Contact waitingYouth = new Contact(
            FirstName = 'Waiting',
            LastName = 'Youth',
            AccountId = household.Id,
            Role__c = 'Youth'
        );
        Contact unenrolledYouth = new Contact(
            FirstName = 'Unenrolled',
            LastName = 'Youth',
            AccountId = household.Id,
            Role__c = 'Youth'
        );
        insert new List<Contact>{
            clearedMentor,
            freshMentor,
            pendingMentor,
            activeYouth,
            waitingYouth,
            unenrolledYouth
        };

        Program__c mentoring = new Program__c(Name = 'One-to-One Mentoring');
        insert mentoring;
        insert new List<Program_Enrollment__c>{
            new Program_Enrollment__c(
                Youth__c = activeYouth.Id,
                Program__c = mentoring.Id,
                Status__c = 'Active',
                Enrollment_Date__c = Date.today()
            ),
            new Program_Enrollment__c(
                Youth__c = waitingYouth.Id,
                Program__c = mentoring.Id,
                Status__c = 'Waiting',
                Enrollment_Date__c = Date.today()
            )
        };
        insert new Mentor_Match__c(
            Mentor__c = clearedMentor.Id,
            Youth__c = activeYouth.Id,
            Status__c = 'Active',
            Start_Date__c = Date.today()
        );
    }

    @IsTest
    static void allowsClearedMentorAndWaitingEnrollment() {
        Contact mentor = contactByLastName('Mentor', 'Fresh');
        Contact youth = contactByLastName('Youth', 'Waiting');

        Test.startTest();
        insert makeMatch(mentor.Id, youth.Id);
        Test.stopTest();

        System.assertEquals(
            1,
            [SELECT COUNT() FROM Mentor_Match__c WHERE Mentor__c = :mentor.Id AND Youth__c = :youth.Id]
        );
    }

    @IsTest
    static void refusesWhenMentorAlreadyHasTwoOtherActiveMatches() {
        Contact mentor = contactByLastName('Mentor', 'Cleared');
        Contact secondYouth = createEnrolledYouth('Second');
        Contact thirdYouth = createEnrolledYouth('Third');
        insert makeMatch(mentor.Id, secondYouth.Id);

        Test.startTest();
        Database.SaveResult result = Database.insert(makeMatch(mentor.Id, thirdYouth.Id), false);
        Test.stopTest();

        assertError(result, 'A mentor may have at most 2');
    }

    @IsTest
    static void refusesUnclearedMentor() {
        Contact mentor = contactByLastName('Mentor', 'Pending');
        Contact youth = contactByLastName('Youth', 'Active');

        Test.startTest();
        Database.SaveResult result = Database.insert(makeMatch(mentor.Id, youth.Id), false);
        Test.stopTest();

        assertError(result, 'Cleared background check');
    }

    @IsTest
    static void refusesDuplicateActivePair() {
        Contact mentor = contactByLastName('Mentor', 'Cleared');
        Contact youth = contactByLastName('Youth', 'Active');

        Test.startTest();
        Database.SaveResult result = Database.insert(makeMatch(mentor.Id, youth.Id), false);
        Test.stopTest();

        assertError(result, 'already has an active match');
    }

    @IsTest
    static void refusesYouthWithoutEligibleEnrollment() {
        Contact mentor = contactByLastName('Mentor', 'Fresh');
        Contact youth = contactByLastName('Youth', 'Unenrolled');

        Test.startTest();
        Database.SaveResult result = Database.insert(makeMatch(mentor.Id, youth.Id), false);
        Test.stopTest();

        assertError(result, 'Active or Waiting One-to-One Mentoring enrollment');
    }

    @IsTest
    static void insertsTwoHundredMatchesInBulk() {
        Account household = [SELECT Id FROM Account WHERE Name = 'Test Household' LIMIT 1];
        Program__c mentoring = [SELECT Id FROM Program__c WHERE Name = 'One-to-One Mentoring' LIMIT 1];
        List<Contact> contacts = new List<Contact>();
        for (Integer i = 0; i < 200; i++) {
            contacts.add(new Contact(
                LastName = 'Bulk Mentor ' + i,
                AccountId = household.Id,
                Role__c = 'Mentor',
                Background_Check_Status__c = 'Cleared'
            ));
            contacts.add(new Contact(
                LastName = 'Bulk Youth ' + i,
                AccountId = household.Id,
                Role__c = 'Youth'
            ));
        }
        insert contacts;

        List<Program_Enrollment__c> enrollments = new List<Program_Enrollment__c>();
        List<Mentor_Match__c> matches = new List<Mentor_Match__c>();
        for (Integer i = 0; i < 200; i++) {
            Contact mentor = contacts[i * 2];
            Contact youth = contacts[i * 2 + 1];
            enrollments.add(new Program_Enrollment__c(
                Youth__c = youth.Id,
                Program__c = mentoring.Id,
                Status__c = 'Active',
                Enrollment_Date__c = Date.today()
            ));
            matches.add(makeMatch(mentor.Id, youth.Id));
        }
        insert enrollments;

        Test.startTest();
        List<Database.SaveResult> results = Database.insert(matches, false);
        Test.stopTest();

        Integer successes = 0;
        for (Database.SaveResult result : results) {
            if (result.isSuccess()) {
                successes++;
            }
        }
        System.assertEquals(200, successes, 'All independent active matches should be accepted.');
    }

    @IsTest
    static void duplicatePairReportsOnlyDuplicateMessageEvenWhenMentorAtLimit() {
        Contact mentor = contactByLastName('Mentor', 'Cleared');
        Contact activeYouth = contactByLastName('Youth', 'Active');
        insert makeMatch(mentor.Id, createEnrolledYouth('Second').Id);

        Test.startTest();
        Database.SaveResult result = Database.insert(makeMatch(mentor.Id, activeYouth.Id), false);
        Test.stopTest();

        System.assertEquals(false, result.isSuccess());
        System.assertEquals(1, result.getErrors().size(), 'Only one error should be reported.');
        String msg = result.getErrors()[0].getMessage();
        System.assert(msg.contains('already has an active match with this youth'), msg);
        System.assert(!msg.contains('at most'), 'Limit message must not appear: ' + msg);
    }

    @IsTest
    static void editingExistingMatchOfOverLimitMentorIsAllowed() {
        Contact mentor = contactByLastName('Mentor', 'Cleared'); // already has 1 Active match from setup
        MentorMatchTriggerHandler.skipValidation = true;
        insert new List<Mentor_Match__c>{
            makeMatch(mentor.Id, createEnrolledYouth('Second').Id),
            makeMatch(mentor.Id, createEnrolledYouth('Third').Id)
        };
        MentorMatchTriggerHandler.skipValidation = false;
        System.assertEquals(3, [SELECT COUNT() FROM Mentor_Match__c WHERE Mentor__c = :mentor.Id AND Status__c = 'Active']);

        Mentor_Match__c existing = [SELECT Id, Start_Date__c FROM Mentor_Match__c WHERE Mentor__c = :mentor.Id LIMIT 1];
        existing.Start_Date__c = Date.today().addDays(-7);

        Test.startTest();
        Database.SaveResult result = Database.update(existing, false);
        Test.stopTest();

        System.assert(result.isSuccess(), 'Editing an unchanged-mentor match should not re-run validation.');
        System.assertEquals(Date.today().addDays(-7), [SELECT Start_Date__c FROM Mentor_Match__c WHERE Id = :existing.Id].Start_Date__c);
    }

    private static Contact contactByLastName(String role, String firstName) {
        return [
            SELECT Id
            FROM Contact
            WHERE FirstName = :firstName AND LastName = :role
            LIMIT 1
        ];
    }

    private static Contact createEnrolledYouth(String firstName) {
        Account household = [SELECT Id FROM Account WHERE Name = 'Test Household' LIMIT 1];
        Program__c mentoring = [SELECT Id FROM Program__c WHERE Name = 'One-to-One Mentoring' LIMIT 1];
        Contact youth = new Contact(
            FirstName = firstName,
            LastName = 'Youth',
            AccountId = household.Id,
            Role__c = 'Youth'
        );
        insert youth;
        insert new Program_Enrollment__c(
            Youth__c = youth.Id,
            Program__c = mentoring.Id,
            Status__c = 'Active',
            Enrollment_Date__c = Date.today()
        );
        return youth;
    }

    private static Mentor_Match__c makeMatch(Id mentorId, Id youthId) {
        return new Mentor_Match__c(
            Mentor__c = mentorId,
            Youth__c = youthId,
            Status__c = 'Active',
            Start_Date__c = Date.today()
        );
    }

    private static void assertError(Database.SaveResult result, String expectedText) {
        System.assertEquals(false, result.isSuccess());
        System.assert(
            result.getErrors()[0].getMessage().contains(expectedText),
            'Expected error containing "' + expectedText + '", got: ' + result.getErrors()[0].getMessage()
        );
    }
}
