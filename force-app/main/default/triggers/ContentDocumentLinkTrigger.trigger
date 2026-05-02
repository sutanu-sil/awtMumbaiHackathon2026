/**
 * ContentDocumentLink Trigger
 * Handles attachment-related operations for various parent objects
 */
trigger ContentDocumentLinkTrigger on ContentDocumentLink (
    after insert
) {
    // Custom Handler Pattern
    ContentDocumentLinkTriggerHandler handler = new ContentDocumentLinkTriggerHandler();
    
    if (Trigger.isAfter) {
        if (Trigger.isInsert) {
            handler.afterInsert(Trigger.new, Trigger.newMap);
        }
    }
}