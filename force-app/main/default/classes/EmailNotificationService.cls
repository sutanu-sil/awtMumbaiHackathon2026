/**
 * Invocable Apex action for sending email notifications.
 * Callable from Flows, Process Builder, and Agentforce.
 * Accepts bulkified List<Request>, returns List<Response>.
 */
public with sharing class EmailNotificationService {

    // ─── Constants ───────────────────────────────────────────────────────

    private static final Integer MAX_DAILY_EMAIL_INVOCATIONS = 5000;
    private static final String ERROR_TYPE_VALIDATION = 'VALIDATION_ERROR';
    private static final String ERROR_TYPE_EMAIL_LIMIT = 'EMAIL_LIMIT_ERROR';

    // ─── Invocable Method ────────────────────────────────────────────────

    /**
     * Sends email notifications to specified recipients.
     * @param requests List of Request inputs containing email details
     * @return List of Response outputs indicating success or failure
     * @example
     * EmailNotificationService.Request req = new EmailNotificationService.Request();
     * req.recipientEmail = 'user@example.com';
     * req.emailSubject = 'Test Subject';
     * req.emailBody = 'Test Body';
     * List<EmailNotificationService.Response> responses = 
     *     EmailNotificationService.sendEmail(new List<EmailNotificationService.Request>{req});
     */
    @InvocableMethod(
        label='Send Email Notification'
        description='Sends an email to the specified recipient with custom subject and body'
        category='Communication'
    )
    public static List<Response> sendEmail(List<Request> requests) {
        List<Response> responses = new List<Response>();

        // Validate inputs
        if (requests == null || requests.isEmpty()) {
            Response errorResponse = new Response();
            errorResponse.isSuccess = false;
            errorResponse.errorMessage = 'No email requests provided';
            errorResponse.errorType = ERROR_TYPE_VALIDATION;
            responses.add(errorResponse);
            return responses;
        }

        // Check email invocation limits
        if (Limits.getEmailInvocations() >= MAX_DAILY_EMAIL_INVOCATIONS) {
            for (Request req : requests) {
                Response errorResponse = new Response();
                errorResponse.isSuccess = false;
                errorResponse.errorMessage = 'Daily email limit reached';
                errorResponse.errorType = ERROR_TYPE_EMAIL_LIMIT;
                responses.add(errorResponse);
            }
            return responses;
        }

        // Process each request
        for (Request req : requests) {
            responses.add(processEmailRequest(req));
        }

        return responses;
    }

    // ─── Private Helpers ─────────────────────────────────────────────────

    /**
     * Processes a single email request and returns a response.
     * Errors are captured in the response, not thrown.
     * @param req The input request containing email details
     * @return A Response with success/error information
     */
    private static Response processEmailRequest(Request req) {
        Response res = new Response();

        try {
            // Validate required fields
            if (String.isBlank(req.recipientEmail)) {
                res.isSuccess = false;
                res.errorMessage = 'Recipient email address is required';
                res.errorType = ERROR_TYPE_VALIDATION;
                return res;
            }

            if (String.isBlank(req.emailSubject)) {
                res.isSuccess = false;
                res.errorMessage = 'Email subject is required';
                res.errorType = ERROR_TYPE_VALIDATION;
                return res;
            }

            if (String.isBlank(req.emailBody)) {
                res.isSuccess = false;
                res.errorMessage = 'Email body is required';
                res.errorType = ERROR_TYPE_VALIDATION;
                return res;
            }

            // Validate email format
            if (!isValidEmail(req.recipientEmail)) {
                res.isSuccess = false;
                res.errorMessage = 'Invalid email address format: ' + req.recipientEmail;
                res.errorType = ERROR_TYPE_VALIDATION;
                return res;
            }

            // Create and send email
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setToAddresses(new List<String>{ req.recipientEmail });
            email.setSubject(req.emailSubject);
            
            // Set body based on HTML flag
            if (req.isHtml != null && req.isHtml) {
                email.setHtmlBody(req.emailBody);
            } else {
                email.setPlainTextBody(req.emailBody);
            }

            // Set optional reply-to address
            if (!String.isBlank(req.replyToEmail)) {
                if (isValidEmail(req.replyToEmail)) {
                    email.setReplyTo(req.replyToEmail);
                } else {
                    res.isSuccess = false;
                    res.errorMessage = 'Invalid reply-to email address format: ' + req.replyToEmail;
                    res.errorType = ERROR_TYPE_VALIDATION;
                    return res;
                }
            }

            // Set optional CC addresses
            if (!String.isBlank(req.ccEmails)) {
                List<String> ccList = req.ccEmails.split(',');
                List<String> validCcList = new List<String>();
                for (String ccEmail : ccList) {
                    String trimmedEmail = ccEmail.trim();
                    if (isValidEmail(trimmedEmail)) {
                        validCcList.add(trimmedEmail);
                    } else {
                        res.isSuccess = false;
                        res.errorMessage = 'Invalid CC email address format: ' + trimmedEmail;
                        res.errorType = ERROR_TYPE_VALIDATION;
                        return res;
                    }
                }
                if (!validCcList.isEmpty()) {
                    email.setCcAddresses(validCcList);
                }
            }

            // Send email
            Messaging.SendEmailResult[] results = Messaging.sendEmail(
                new List<Messaging.SingleEmailMessage>{ email }
            );

            // Check result
            if (results[0].isSuccess()) {
                res.isSuccess = true;
                res.emailSent = true;
                res.recipientEmail = req.recipientEmail;
            } else {
                res.isSuccess = false;
                res.emailSent = false;
                res.errorMessage = results[0].getErrors()[0].getMessage();
                res.errorType = 'SEND_EMAIL_ERROR';
            }

        } catch (Exception e) {
            res.isSuccess = false;
            res.emailSent = false;
            res.errorMessage = e.getMessage();
            res.errorType = e.getTypeName();
        }

        return res;
    }

    /**
     * Validates email address format using a simple regex pattern.
     * @param email The email address to validate
     * @return True if the email format is valid, false otherwise
     */
    private static Boolean isValidEmail(String email) {
        if (String.isBlank(email)) {
            return false;
        }
        // Basic email validation pattern
        String emailRegex = '^[a-zA-Z0-9._-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$';
        Pattern pattern = Pattern.compile(emailRegex);
        Matcher matcher = pattern.matcher(email.trim());
        return matcher.matches();
    }

    // ─── Request / Response DTOs ─────────────────────────────────────────

    /**
     * Input parameters from the calling Flow or Agent Action
     */
    public class Request {
        @InvocableVariable(
            label='Recipient Email Address' 
            description='The email address to send the notification to' 
            required=true
        )
        public String recipientEmail;

        @InvocableVariable(
            label='Email Subject' 
            description='The subject line of the email' 
            required=true
        )
        public String emailSubject;

        @InvocableVariable(
            label='Email Body' 
            description='The body content of the email' 
            required=true
        )
        public String emailBody;

        @InvocableVariable(
            label='Is HTML' 
            description='Whether the email body contains HTML (default: false)' 
            required=false
        )
        public Boolean isHtml;

        @InvocableVariable(
            label='Reply-To Email' 
            description='Optional reply-to email address' 
            required=false
        )
        public String replyToEmail;

        @InvocableVariable(
            label='CC Email Addresses' 
            description='Optional comma-separated list of CC email addresses' 
            required=false
        )
        public String ccEmails;
    }

    /**
     * Output results returned to the calling Flow or Agent Action
     */
    public class Response {
        @InvocableVariable(
            label='Success' 
            description='Whether the email was sent successfully'
        )
        public Boolean isSuccess;

        @InvocableVariable(
            label='Email Sent' 
            description='Confirmation that the email was sent'
        )
        public Boolean emailSent;

        @InvocableVariable(
            label='Recipient Email' 
            description='The email address the notification was sent to'
        )
        public String recipientEmail;

        @InvocableVariable(
            label='Error Message' 
            description='Error details if the action failed'
        )
        public String errorMessage;

        @InvocableVariable(
            label='Error Type' 
            description='Exception type name if the action failed'
        )
        public String errorType;
    }
}