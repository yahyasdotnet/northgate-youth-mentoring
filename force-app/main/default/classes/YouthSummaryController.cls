public with sharing class YouthSummaryController {
    private static final Integer OVERDUE_DAYS = 21; // "three weeks" from the kickoff call
    private static final String STUDY_HALL = 'Saturday Study Hall';
    private static final String MENTORING = 'One-to-One Mentoring';

    public class Person { @AuraEnabled public String name; @AuraEnabled public String phone; }
    public class Enrollment { @AuraEnabled public String program; @AuraEnabled public String status; @AuraEnabled public Date enrolledOn; }
    public class Meeting { @AuraEnabled public Date meetingDate; @AuraEnabled public Integer minutes; @AuraEnabled public String mentor; }

    public class Summary {
        @AuraEnabled public Boolean isYouth = false;
        @AuraEnabled public String youthName;
        @AuraEnabled public String household;
        @AuraEnabled public List<Person> guardians = new List<Person>();
        @AuraEnabled public List<Enrollment> enrollments = new List<Enrollment>();
        @AuraEnabled public String mentorName;
        @AuraEnabled public Date lastMeeting;
        @AuraEnabled public Integer daysSinceMeeting;
        @AuraEnabled public Boolean meetingOverdue = false;
        @AuraEnabled public Boolean waiting = false;
        @AuraEnabled public Date waitingSince;
        @AuraEnabled public Integer waitingDays;
        @AuraEnabled public List<Meeting> meetings = new List<Meeting>();
        @AuraEnabled public Boolean registeredStudyHall = false;
        @AuraEnabled public Integer visits = 0;
        @AuraEnabled public Integer saturdaysSoFar = 0;
        @AuraEnabled public Date lastSaturday;
        @AuraEnabled public Boolean cameLastSaturday = false;
    }

    @AuraEnabled(cacheable=true)
    public static Summary getSummary(Id contactId) {
        Summary s = new Summary();
        Contact youth = [SELECT Id, FirstName, LastName, AccountId, Account.Name, Role__c
                         FROM Contact WHERE Id = :contactId WITH USER_MODE LIMIT 1];
        s.youthName = youth.FirstName + ' ' + youth.LastName;
        s.isYouth = youth.Role__c != null && youth.Role__c.contains('Youth');
        if (!s.isYouth) { return s; }
        s.household = youth.Account != null ? youth.Account.Name : null;
        Date today = Date.today();

        if (youth.AccountId != null) {
            for (Contact g : [SELECT FirstName, LastName, Phone FROM Contact
                              WHERE AccountId = :youth.AccountId AND Id != :youth.Id
                              AND Role__c INCLUDES ('Guardian')
                              WITH USER_MODE ORDER BY LastName, FirstName]) {
                Person p = new Person();
                p.name = g.FirstName + ' ' + g.LastName;
                p.phone = g.Phone;
                s.guardians.add(p);
            }
        }

        for (Program_Enrollment__c e : [SELECT Program__r.Name, Status__c, Enrollment_Date__c
                                        FROM Program_Enrollment__c WHERE Youth__c = :contactId
                                        WITH USER_MODE ORDER BY Enrollment_Date__c DESC]) {
            Enrollment en = new Enrollment();
            en.program = e.Program__r.Name;
            en.status = e.Status__c;
            en.enrolledOn = e.Enrollment_Date__c;
            s.enrollments.add(en);
            if (e.Program__r.Name == STUDY_HALL && e.Status__c == 'Active') { s.registeredStudyHall = true; }
            if (e.Program__r.Name == MENTORING && e.Status__c == 'Waiting') {
                s.waiting = true;
                s.waitingSince = e.Enrollment_Date__c;
                if (e.Enrollment_Date__c != null) { s.waitingDays = e.Enrollment_Date__c.daysBetween(today); }
            }
        }

        List<Mentor_Match__c> matches = [SELECT Mentor__r.Name FROM Mentor_Match__c
                                         WHERE Youth__c = :contactId AND Status__c = 'Active'
                                         WITH USER_MODE ORDER BY Start_Date__c DESC LIMIT 1];
        if (!matches.isEmpty()) { s.mentorName = matches[0].Mentor__r.Name; s.waiting = false; }

        for (Mentoring_Meeting__c mt : [SELECT Meeting_Date__c, Duration_Minutes__c, Match__r.Mentor__r.Name
                                        FROM Mentoring_Meeting__c WHERE Match__r.Youth__c = :contactId
                                        WITH USER_MODE ORDER BY Meeting_Date__c DESC LIMIT 5]) {
            Meeting m = new Meeting();
            m.meetingDate = mt.Meeting_Date__c;
            m.minutes = mt.Duration_Minutes__c == null ? null : mt.Duration_Minutes__c.intValue();
            m.mentor = mt.Match__r.Mentor__r.Name;
            s.meetings.add(m);
        }
        if (!s.meetings.isEmpty()) {
            s.lastMeeting = s.meetings[0].meetingDate;
            s.daysSinceMeeting = s.lastMeeting.daysBetween(today);
        }
        if (s.mentorName != null) {
            s.meetingOverdue = s.lastMeeting == null || s.daysSinceMeeting > OVERDUE_DAYS;
        }

        Date termStart = termStart(today);
        Date lastSat = lastSaturday(today);
        s.lastSaturday = lastSat;
        Set<Date> visitDates = new Set<Date>();
        for (Study_Hall_Attendance__c a : [SELECT Attendance_Date__c FROM Study_Hall_Attendance__c
                                           WHERE Youth__c = :contactId AND Attendance_Date__c >= :termStart
                                           WITH USER_MODE]) {
            visitDates.add(a.Attendance_Date__c);
        }
        s.visits = visitDates.size();
        s.cameLastSaturday = visitDates.contains(lastSat);
        Date d = termStart.addDays(Math.mod(6 - dow(termStart) + 7, 7)); // first Saturday on/after term start
        while (d <= lastSat) { s.saturdaysSoFar++; d = d.addDays(7); }
        return s;
    }

    private static Date termStart(Date today) {
        List<Program__c> p = [SELECT Term_Start__c FROM Program__c
                              WHERE Name = :STUDY_HALL AND Term_Start__c != null WITH USER_MODE LIMIT 1];
        return p.isEmpty() ? today.addDays(-91) : p[0].Term_Start__c;
    }
    // 0 = Sunday ... 6 = Saturday, independent of the user's locale (7 Jan 1900 was a Sunday)
    private static Integer dow(Date d) { return Math.mod(Date.newInstance(1900, 1, 7).daysBetween(d), 7); }
    private static Date lastSaturday(Date d) { return d.addDays(-Math.mod(dow(d) + 1, 7)); }
}
