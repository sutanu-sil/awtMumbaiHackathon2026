public without sharing class updateFATRecord {
    @InvocableMethod (label='Update FAT Status' description='Update FAT Status')
    public static List<String> updateFAT(List<String> recordId) {
        try {
            List<FinancialAccountTransaction> fatList = [SELECT Id, Status FROM FinancialAccountTransaction WHERE Id = :recordId[0]];
            if(!fatList.isEmpty()) {
                fatList[0].Status = 'Dispute';
            }
            update fatList; 
            return new List<String>{'Success'};
        }
        catch (Exception ex) {
            System.debug(ex);
            return new List<String>{'Error'};
        }
    }
}