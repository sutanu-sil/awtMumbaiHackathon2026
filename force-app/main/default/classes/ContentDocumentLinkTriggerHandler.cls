/**
 * Handler class for ContentDocumentLink trigger operations.
 * Processes attachment uploads to various parent objects including MessagingSession.
 */
public with sharing class ContentDocumentLinkTriggerHandler {
    
    // ─── Constants ───────────────────────────────────────────────────────
    private static final String ERROR_NULL_INPUT = 'ContentDocumentLink records cannot be null or empty';
    private static String messagingSessionPrefix;
    
    // ─── Static Initializer ──────────────────────────────────────────────
    
    static {
        // Dynamically get MessagingSession object key prefix
        Schema.DescribeSObjectResult describe = MessagingSession.SObjectType.getDescribe();
        messagingSessionPrefix = describe.getKeyPrefix();
    }
    
    // ─── Public Handler Methods ──────────────────────────────────────────
    
    /**
     * Handles after insert operations on ContentDocumentLink
     * @param newRecords List of newly inserted ContentDocumentLink records
     * @param newRecordsMap Map of newly inserted ContentDocumentLink records by Id
     */
    public void afterInsert(List<ContentDocumentLink> newRecords, Map<Id, ContentDocumentLink> newRecordsMap) {
        // Guard clause
        if (newRecords == null || newRecords.isEmpty()) {
            return;
        }
        
        System.debug(LoggingLevel.DEBUG, 'ContentDocumentLinkTriggerHandler.afterInsert - Processing ' + newRecords.size() + ' records');
        System.debug(LoggingLevel.DEBUG, 'MessagingSession prefix: ' + messagingSessionPrefix);
        
        // Filter for MessagingSession-related ContentDocumentLinks
        Set<Id> messagingSessionIds = new Set<Id>();
        List<ContentDocumentLink> messagingSessionLinks = new List<ContentDocumentLink>();
        
        for (ContentDocumentLink cdl : newRecords) {
            System.debug(LoggingLevel.DEBUG, 'Checking ContentDocumentLink - LinkedEntityId: ' + cdl.LinkedEntityId + ', ContentDocumentId: ' + cdl.ContentDocumentId);
            
            if (isMessagingSessionRecord(cdl.LinkedEntityId)) {
                System.debug(LoggingLevel.DEBUG, 'Found MessagingSession attachment: ' + cdl.LinkedEntityId);
                messagingSessionIds.add(cdl.LinkedEntityId);
                messagingSessionLinks.add(cdl);
            }
        }
        
        System.debug(LoggingLevel.DEBUG, 'Found ' + messagingSessionLinks.size() + ' MessagingSession-related ContentDocumentLinks');
        
        // Process MessagingSession attachments if any
        if (!messagingSessionLinks.isEmpty()) {
            processMessagingSessionAttachments(messagingSessionLinks, messagingSessionIds);
        }
    }
    
    // ─── Private Helper Methods ──────────────────────────────────────────
    
    /**
     * Checks if the given Id belongs to a MessagingSession record
     * @param recordId The Id to check
     * @return True if the Id is a MessagingSession Id
     */
    private Boolean isMessagingSessionRecord(Id recordId) {
        if (recordId == null) {
            return false;
        }
        
        String idString = String.valueOf(recordId);
        Boolean isMatch = idString.startsWith(messagingSessionPrefix);
        System.debug(LoggingLevel.DEBUG, 'isMessagingSessionRecord - RecordId: ' + recordId + ', Prefix: ' + messagingSessionPrefix + ', IsMatch: ' + isMatch);
        return isMatch;
    }
    
    /**
     * Processes attachments uploaded to MessagingSession records
     * @param contentDocumentLinks List of ContentDocumentLink records for MessagingSessions
     * @param messagingSessionIds Set of MessagingSession Ids
     */
    private void processMessagingSessionAttachments(
        List<ContentDocumentLink> contentDocumentLinks,
        Set<Id> messagingSessionIds
    ) {
        try {
            System.debug(LoggingLevel.DEBUG, 'processMessagingSessionAttachments - Processing ' + contentDocumentLinks.size() + ' ContentDocumentLinks');
            
            // Query MessagingSession records to get associated Case Ids
            Map<Id, Id> messagingSessionToCaseMap = queryMessagingSessionCases(messagingSessionIds);
            System.debug(LoggingLevel.DEBUG, 'Found ' + messagingSessionToCaseMap.size() + ' MessagingSessions with Cases');
            
            // Build Document_Details__c records
            List<Document_Details__c> documentDetailsToInsert = new List<Document_Details__c>();
            
            for (ContentDocumentLink cdl : contentDocumentLinks) {
                Document_Details__c docDetail = new Document_Details__c();
                
                // Set ContentDocumentLink lookup field
                docDetail.ContentDocumentLink_Id__c = cdl.Id;
                
                // Set MessagingSession lookup field
                docDetail.Messaging_Session__c = cdl.LinkedEntityId;
                
                // Get associated Case Id if exists
                Id caseId = messagingSessionToCaseMap.get(cdl.LinkedEntityId);
                if (caseId != null) {
                    docDetail.Case__c = caseId;
                    System.debug(LoggingLevel.DEBUG, 'Creating Document_Details__c - MessagingSession: ' + cdl.LinkedEntityId + ', ContentLink: ' + cdl.Id + ', Case: ' + caseId);
                } else {
                    System.debug(LoggingLevel.DEBUG, 'Creating Document_Details__c - MessagingSession: ' + cdl.LinkedEntityId + ', ContentLink: ' + cdl.Id + ' (no Case)');
                }
                
                documentDetailsToInsert.add(docDetail);
            }
            
            // Insert Document_Details__c records
            if (!documentDetailsToInsert.isEmpty()) {
                System.debug(LoggingLevel.DEBUG, 'Inserting ' + documentDetailsToInsert.size() + ' Document_Details__c records');
                Database.SaveResult[] results = Database.insert(documentDetailsToInsert, false);
                
                // Log any partial failures
                logInsertFailures(results, documentDetailsToInsert);
                
                // Log success count
                Integer successCount = 0;
                for (Database.SaveResult result : results) {
                    if (result.isSuccess()) {
                        successCount++;
                    }
                }
                System.debug(LoggingLevel.DEBUG, 'Successfully inserted ' + successCount + ' Document_Details__c records');
            }
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error processing MessagingSession attachments: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            // In a trigger context, we may want to add errors to the records
            // However, after insert context doesn't allow addError, so we log instead
        }
    }
    
    /**
     * Queries MessagingSession records to retrieve associated Case Ids
     * @param messagingSessionIds Set of MessagingSession Ids
     * @return Map of MessagingSession Id to Case Id
     */
    private Map<Id, Id> queryMessagingSessionCases(Set<Id> messagingSessionIds) {
        Map<Id, Id> sessionToCaseMap = new Map<Id, Id>();
        
        System.debug(LoggingLevel.DEBUG, 'Querying ' + messagingSessionIds.size() + ' MessagingSessions');
        
        // Query MessagingSession with Case relationship
        List<MessagingSession> sessions = [
            SELECT Id, CaseId
            FROM MessagingSession
            WHERE Id IN :messagingSessionIds
            WITH USER_MODE
        ];
        
        System.debug(LoggingLevel.DEBUG, 'Retrieved ' + sessions.size() + ' MessagingSession records');
        
        for (MessagingSession session : sessions) {
            System.debug(LoggingLevel.DEBUG, 'MessagingSession Id: ' + session.Id + ', CaseId: ' + session.CaseId);
            if (session.CaseId != null) {
                sessionToCaseMap.put(session.Id, session.CaseId);
            }
        }
        
        return sessionToCaseMap;
    }
    
    /**
     * Logs any failures from Database.insert operations
     * @param results Array of SaveResult from Database.insert
     * @param records List of records that were attempted to be inserted
     */
    private void logInsertFailures(Database.SaveResult[] results, List<Document_Details__c> records) {
        for (Integer i = 0; i < results.size(); i++) {
            if (!results[i].isSuccess()) {
                String errorMsg = 'Failed to insert Document_Details__c record. ';
                errorMsg += 'Messaging_Session__c: ' + records[i].Messaging_Session__c + ', ';
                errorMsg += 'ContentDocumentLink_Id__c: ' + records[i].ContentDocumentLink_Id__c + '. ';
                errorMsg += 'Errors: ';
                
                for (Database.Error err : results[i].getErrors()) {
                    errorMsg += err.getStatusCode() + ': ' + err.getMessage() + '; ';
                }
                
                System.debug(LoggingLevel.ERROR, errorMsg);
            }
        }
    }
}