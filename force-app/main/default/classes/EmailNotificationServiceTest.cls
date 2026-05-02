/**
 * Test class for EmailNotificationService.
 * Tests email sending functionality with bulk operations (251+ records),
 * positive/negative paths, validation, and exception handling.
 */
@isTest
private class EmailNotificationServiceTest {

    private static final String VALID_EMAIL = 'test@example.com';
    private static final String VALID_EMAIL_2 = 'test2@example.com';
    private static final String INVALID_EMAIL = 'invalid-email';
    private static final String TEST_SUBJECT = 'Test Email Subject';
    private static final String TEST_BODY = 'Test email body content';
    private static final String TEST_HTML_BODY = '<h1>Test HTML</h1><p>Body content</p>';

    // ─── Positive Tests ───────────────────────────────────────────────────

    @isTest
    static void shouldSendEmail_WhenValidRequest() {
        // Given
        EmailNotificationService.Request req = new EmailNotificationService.Request();
        req.recipientEmail = VALID_EMAIL;
        req.emailSubject = TEST_SUBJECT;
        req.emailBody = TEST_BODY;

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>{ req });
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one response');
        EmailNotificationService.Response res = responses[0];
        Assert.isTrue(res.isSuccess, 'Email should be sent successfully');
        Assert.isTrue(res.emailSent, 'Email sent flag should be true');
        Assert.areEqual(VALID_EMAIL, res.recipientEmail, 'Recipient email should match');
        Assert.isNull(res.errorMessage, 'Error message should be null for success');
    }

    @isTest
    static void shouldSendHtmlEmail_WhenIsHtmlTrue() {
        // Given
        EmailNotificationService.Request req = new EmailNotificationService.Request();
        req.recipientEmail = VALID_EMAIL;
        req.emailSubject = TEST_SUBJECT;
        req.emailBody = TEST_HTML_BODY;
        req.isHtml = true;

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>{ req });
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one response');
        Assert.isTrue(responses[0].isSuccess, 'HTML email should be sent successfully');
        Assert.isTrue(responses[0].emailSent, 'Email sent flag should be true');
    }

    @isTest
    static void shouldSendEmailWithReplyTo_WhenReplyToProvided() {
        // Given
        EmailNotificationService.Request req = new EmailNotificationService.Request();
        req.recipientEmail = VALID_EMAIL;
        req.emailSubject = TEST_SUBJECT;
        req.emailBody = TEST_BODY;
        req.replyToEmail = VALID_EMAIL_2;

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>{ req });
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one response');
        Assert.isTrue(responses[0].isSuccess, 'Email with reply-to should be sent successfully');
        Assert.isTrue(responses[0].emailSent, 'Email sent flag should be true');
    }

    @isTest
    static void shouldSendEmailWithCC_WhenCCProvided() {
        // Given
        EmailNotificationService.Request req = new EmailNotificationService.Request();
        req.recipientEmail = VALID_EMAIL;
        req.emailSubject = TEST_SUBJECT;
        req.emailBody = TEST_BODY;
        req.ccEmails = 'cc1@example.com, cc2@example.com';

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>{ req });
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one response');
        Assert.isTrue(responses[0].isSuccess, 'Email with CC should be sent successfully');
        Assert.isTrue(responses[0].emailSent, 'Email sent flag should be true');
    }

    @isTest
    static void shouldHandleBulkRequests_WhenProcessing251() {
        // Given
        List<EmailNotificationService.Request> requests = new List<EmailNotificationService.Request>();
        for (Integer i = 0; i < 251; i++) {
            EmailNotificationService.Request req = new EmailNotificationService.Request();
            req.recipientEmail = 'user' + i + '@example.com';
            req.emailSubject = TEST_SUBJECT + ' ' + i;
            req.emailBody = TEST_BODY + ' ' + i;
            requests.add(req);
        }

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(requests);
        Test.stopTest();

        // Then
        Assert.areEqual(251, responses.size(), 'Should return 251 responses');
        Integer successCount = 0;
        for (EmailNotificationService.Response res : responses) {
            if (res.isSuccess) {
                successCount++;
            }
        }
        Assert.areEqual(251, successCount, 'All 251 emails should be sent successfully');
    }

    // ─── Negative Tests ───────────────────────────────────────────────────

    @isTest
    static void shouldReturnError_WhenNullRequests() {
        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(null);
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one error response');
        EmailNotificationService.Response res = responses[0];
        Assert.isFalse(res.isSuccess, 'Should not be successful');
        Assert.areEqual('No email requests provided', res.errorMessage, 
            'Error message should indicate no requests');
        Assert.areEqual('VALIDATION_ERROR', res.errorType, 'Error type should be validation');
    }

    @isTest
    static void shouldReturnError_WhenEmptyRequests() {
        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>());
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one error response');
        Assert.isFalse(responses[0].isSuccess, 'Should not be successful');
        Assert.areEqual('No email requests provided', responses[0].errorMessage, 
            'Error message should indicate no requests');
    }

    @isTest
    static void shouldReturnError_WhenRecipientEmailBlank() {
        // Given
        EmailNotificationService.Request req = new EmailNotificationService.Request();
        req.recipientEmail = '';
        req.emailSubject = TEST_SUBJECT;
        req.emailBody = TEST_BODY;

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>{ req });
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one response');
        EmailNotificationService.Response res = responses[0];
        Assert.isFalse(res.isSuccess, 'Should not be successful');
        Assert.areEqual('Recipient email address is required', res.errorMessage, 
            'Error message should indicate missing email');
        Assert.areEqual('VALIDATION_ERROR', res.errorType, 'Error type should be validation');
    }

    @isTest
    static void shouldReturnError_WhenRecipientEmailNull() {
        // Given
        EmailNotificationService.Request req = new EmailNotificationService.Request();
        req.recipientEmail = null;
        req.emailSubject = TEST_SUBJECT;
        req.emailBody = TEST_BODY;

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>{ req });
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one response');
        Assert.isFalse(responses[0].isSuccess, 'Should not be successful');
        Assert.areEqual('Recipient email address is required', responses[0].errorMessage, 
            'Error message should indicate missing email');
    }

    @isTest
    static void shouldReturnError_WhenSubjectBlank() {
        // Given
        EmailNotificationService.Request req = new EmailNotificationService.Request();
        req.recipientEmail = VALID_EMAIL;
        req.emailSubject = '';
        req.emailBody = TEST_BODY;

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>{ req });
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one response');
        Assert.isFalse(responses[0].isSuccess, 'Should not be successful');
        Assert.areEqual('Email subject is required', responses[0].errorMessage, 
            'Error message should indicate missing subject');
    }

    @isTest
    static void shouldReturnError_WhenBodyBlank() {
        // Given
        EmailNotificationService.Request req = new EmailNotificationService.Request();
        req.recipientEmail = VALID_EMAIL;
        req.emailSubject = TEST_SUBJECT;
        req.emailBody = '';

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>{ req });
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one response');
        Assert.isFalse(responses[0].isSuccess, 'Should not be successful');
        Assert.areEqual('Email body is required', responses[0].errorMessage, 
            'Error message should indicate missing body');
    }

    @isTest
    static void shouldReturnError_WhenRecipientEmailInvalid() {
        // Given
        EmailNotificationService.Request req = new EmailNotificationService.Request();
        req.recipientEmail = INVALID_EMAIL;
        req.emailSubject = TEST_SUBJECT;
        req.emailBody = TEST_BODY;

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>{ req });
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one response');
        EmailNotificationService.Response res = responses[0];
        Assert.isFalse(res.isSuccess, 'Should not be successful');
        Assert.isTrue(res.errorMessage.contains('Invalid email address format'), 
            'Error message should indicate invalid email format');
        Assert.areEqual('VALIDATION_ERROR', res.errorType, 'Error type should be validation');
    }

    @isTest
    static void shouldReturnError_WhenReplyToEmailInvalid() {
        // Given
        EmailNotificationService.Request req = new EmailNotificationService.Request();
        req.recipientEmail = VALID_EMAIL;
        req.emailSubject = TEST_SUBJECT;
        req.emailBody = TEST_BODY;
        req.replyToEmail = INVALID_EMAIL;

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>{ req });
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one response');
        EmailNotificationService.Response res = responses[0];
        Assert.isFalse(res.isSuccess, 'Should not be successful');
        Assert.isTrue(res.errorMessage.contains('Invalid reply-to email address format'), 
            'Error message should indicate invalid reply-to format');
        Assert.areEqual('VALIDATION_ERROR', res.errorType, 'Error type should be validation');
    }

    @isTest
    static void shouldReturnError_WhenCCEmailInvalid() {
        // Given
        EmailNotificationService.Request req = new EmailNotificationService.Request();
        req.recipientEmail = VALID_EMAIL;
        req.emailSubject = TEST_SUBJECT;
        req.emailBody = TEST_BODY;
        req.ccEmails = 'valid@example.com, ' + INVALID_EMAIL;

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>{ req });
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one response');
        EmailNotificationService.Response res = responses[0];
        Assert.isFalse(res.isSuccess, 'Should not be successful');
        Assert.isTrue(res.errorMessage.contains('Invalid CC email address format'), 
            'Error message should indicate invalid CC format');
        Assert.areEqual('VALIDATION_ERROR', res.errorType, 'Error type should be validation');
    }

    // ─── Edge Case Tests ──────────────────────────────────────────────────

    @isTest
    static void shouldHandleMixedResults_WhenSomeRequestsInvalid() {
        // Given
        List<EmailNotificationService.Request> requests = new List<EmailNotificationService.Request>();
        
        // Valid request
        EmailNotificationService.Request validReq = new EmailNotificationService.Request();
        validReq.recipientEmail = VALID_EMAIL;
        validReq.emailSubject = TEST_SUBJECT;
        validReq.emailBody = TEST_BODY;
        requests.add(validReq);
        
        // Invalid request
        EmailNotificationService.Request invalidReq = new EmailNotificationService.Request();
        invalidReq.recipientEmail = INVALID_EMAIL;
        invalidReq.emailSubject = TEST_SUBJECT;
        invalidReq.emailBody = TEST_BODY;
        requests.add(invalidReq);

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(requests);
        Test.stopTest();

        // Then
        Assert.areEqual(2, responses.size(), 'Should return two responses');
        Assert.isTrue(responses[0].isSuccess, 'First request should succeed');
        Assert.isFalse(responses[1].isSuccess, 'Second request should fail');
    }

    @isTest
    static void shouldHandleWhitespace_WhenCCEmailsHaveSpaces() {
        // Given
        EmailNotificationService.Request req = new EmailNotificationService.Request();
        req.recipientEmail = VALID_EMAIL;
        req.emailSubject = TEST_SUBJECT;
        req.emailBody = TEST_BODY;
        req.ccEmails = '  cc1@example.com  ,  cc2@example.com  ';

        // When
        Test.startTest();
        List<EmailNotificationService.Response> responses = 
            EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>{ req });
        Test.stopTest();

        // Then
        Assert.areEqual(1, responses.size(), 'Should return one response');
        Assert.isTrue(responses[0].isSuccess, 'Should handle whitespace in CC emails');
        Assert.isTrue(responses[0].emailSent, 'Email sent flag should be true');
    }
}