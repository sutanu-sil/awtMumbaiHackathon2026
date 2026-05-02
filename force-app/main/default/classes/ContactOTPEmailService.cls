/**
 * Invocable Apex action for sending OTP verification emails to Contacts.
 * Uses the OTP_Verification_Email_HTML email template.
 * Callable from Flows, Process Builder, and Agentforce.
 */
public with sharing class ContactOTPEmailService {

    // ─── Constants ───────────────────────────────────────────────────────

    private static final String TEMPLATE_DEVELOPER_NAME = 'OTP_Verification_Email_HTML';
    private static final String ERROR_TYPE_VALIDATION = 'VALIDATION_ERROR';
    private static final String ERROR_TYPE_TEMPLATE_NOT_FOUND = 'TEMPLATE_NOT_FOUND';
    private static final String ERROR_TYPE_EMAIL_SEND = 'EMAIL_SEND_ERROR';
    private static final String ERROR_TYPE_OTP_UPDATE = 'OTP_UPDATE_ERROR';
    private static final Integer OTP_LENGTH = 5;

    // ─── Invocable Method ────────────────────────────────────────────────

    /**
     * Sends OTP verification email to the specified Contact using email template.
     * @param requests List of Request inputs containing Contact record
     * @return List of Response outputs indicating success or failure
     * @example
     * ContactOTPEmailService.Request req = new ContactOTPEmailService.Request();
     * req.contactRecord = [SELECT Id, Email FROM Contact WHERE Id = :contactId];
     * List<ContactOTPEmailService.Response> responses = 
     *     ContactOTPEmailService.sendOTPEmail(new List<ContactOTPEmailService.Request>{req});
     */
    @InvocableMethod(
        label='Send OTP Email to Contact'
        description='Sends OTP verification email to a Contact using the OTP_Verification_Email_HTML template'
        category='Communication'
    )
    public static List<Response> sendOTPEmail(List<Request> requests) {
        List<Response> responses = new List<Response>();

        // Validate inputs
        if (requests == null || requests.isEmpty()) {
            Response errorResponse = new Response();
            errorResponse.isSuccess = false;
            errorResponse.errorMessage = 'No contact request provided';
            errorResponse.errorType = ERROR_TYPE_VALIDATION;
            responses.add(errorResponse);
            return responses;
        }

        // Get email template
        EmailTemplate template = getEmailTemplate();
        if (template == null) {
            for (Request req : requests) {
                Response errorResponse = new Response();
                errorResponse.isSuccess = false;
                errorResponse.errorMessage = 'Email template "' + TEMPLATE_DEVELOPER_NAME + '" not found';
                errorResponse.errorType = ERROR_TYPE_TEMPLATE_NOT_FOUND;
                responses.add(errorResponse);
            }
            return responses;
        }

        // Process each request
        for (Request req : requests) {
            responses.add(processEmailRequest(req, template.Id));
        }

        return responses;
    }

    // ─── Private Helpers ─────────────────────────────────────────────────

    /**
     * Retrieves the OTP email template.
     * @return EmailTemplate record or null if not found
     */
    private static EmailTemplate getEmailTemplate() {
        try {
            return [
                SELECT Id, DeveloperName, Name
                FROM EmailTemplate
                WHERE DeveloperName = :TEMPLATE_DEVELOPER_NAME
                LIMIT 1
            ];
        } catch (QueryException e) {
            return null;
        }
    }

    /**
     * Generates a random 5-digit OTP code.
     * @return String containing a 5-digit numeric code
     */
    private static String generateOTP() {
        // Generate a random number between 10000 and 99999 (5 digits)
        Integer randomNum = Integer.valueOf(Math.floor(Math.random() * 90000) + 10000);
        return String.valueOf(randomNum);
    }

    /**
     * Updates the Contact record with a new OTP code.
     * @param contactId The ID of the Contact to update
     * @param otpCode The OTP code to store
     * @return Boolean indicating success or failure
     */
    private static Boolean updateContactOTP(Id contactId, String otpCode) {
        try {
            Contact contactToUpdate = new Contact(
                Id = contactId,
                OTP_Code__c = otpCode
            );
            update contactToUpdate;
            return true;
        } catch (DmlException e) {
            System.debug('Error updating Contact OTP: ' + e.getMessage());
            return false;
        }
    }

    /**
     * Processes a single email request and returns a response.
     * @param req The input request containing Contact record
     * @param templateId The email template ID to use
     * @return A Response with success/error information
     */
    private static Response processEmailRequest(Request req, Id templateId) {
        Response res = new Response();

        try {
            // Validate Contact record
            if (req.contactRecord == null) {
                res.isSuccess = false;
                res.errorMessage = 'Contact record is required';
                res.errorType = ERROR_TYPE_VALIDATION;
                return res;
            }

            // Validate Contact has an email address
            if (String.isBlank(req.contactRecord.Email)) {
                res.isSuccess = false;
                res.errorMessage = 'Contact does not have an email address';
                res.errorType = ERROR_TYPE_VALIDATION;
                return res;
            }

            // Generate and store OTP code
            String otpCode = generateOTP();
            Boolean otpUpdated = updateContactOTP(req.contactRecord.Id, otpCode);
            
            if (!otpUpdated) {
                res.isSuccess = false;
                res.errorMessage = 'Failed to update Contact with OTP code';
                res.errorType = ERROR_TYPE_OTP_UPDATE;
                return res;
            }

            // Create and send email using template
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setTargetObjectId(req.contactRecord.Id);
            email.setTemplateId(templateId);
            email.setSaveAsActivity(false); // Don't save as activity since we're using template

            // Send email
            Messaging.SendEmailResult[] results = Messaging.sendEmail(
                new List<Messaging.SingleEmailMessage>{ email }
            );

            // Check result
            if (results[0].isSuccess()) {
                res.isSuccess = true;
                res.emailSent = true;
                res.recipientEmail = req.contactRecord.Email;
                res.contactId = req.contactRecord.Id;
                res.otpCode = otpCode;
            } else {
                res.isSuccess = false;
                res.emailSent = false;
                res.errorMessage = results[0].getErrors()[0].getMessage();
                res.errorType = ERROR_TYPE_EMAIL_SEND;
            }

        } catch (Exception e) {
            res.isSuccess = false;
            res.emailSent = false;
            res.errorMessage = e.getMessage();
            res.errorType = e.getTypeName();
        }

        return res;
    }

    // ─── Request / Response DTOs ─────────────────────────────────────────

    /**
     * Input parameters from the calling Flow or Agent Action
     */
    public class Request {
        @InvocableVariable(
            label='Contact Record' 
            description='The Contact record to send the OTP email to' 
            required=true
        )
        public Contact contactRecord;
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
            label='Contact ID' 
            description='The Contact ID the email was sent to'
        )
        public String contactId;

        @InvocableVariable(
            label='OTP Code' 
            description='The generated OTP code that was sent'
        )
        public String otpCode;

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