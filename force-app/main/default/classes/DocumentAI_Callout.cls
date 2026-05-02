public without sharing class DocumentAI_Callout {
    public class AccountName {
        @InvocableVariable(required=true)
        public String Name;
    }

    @InvocableMethod(label='Preview bill PDF' description='Preview bill PDF')
    public static List<String> requestDocumentAI(List<MessagingSession> msgSession) {
        List<String> results = new List<String>();

        // String accId = accounts[0].Id;
        
        List<ContentDocumentLink> contentDocLink = [SELECT Id, LinkedEntityId, ContentDocumentId, ContentDocument.FileExtension FROM ContentDocumentLink WHERE LinkedEntityId =: msgSession[0].Id];
        
        ContentVersion fileToProcess = [
            SELECT VersionData
            FROM ContentVersion
            WHERE ContentDocumentId =: contentDocLink[0].ContentDocumentId
            ORDER BY VersionNumber DESC
            LIMIT 1
        ];

        if (fileToProcess == null) {
            System.debug('Error: No file found');
            results.add('Error - No file Found');
            return results;
        }

        String fileDataAsBase64 = EncodingUtil.base64Encode(fileToProcess.VersionData);

        HttpRequest req = new HttpRequest();
        String endpoint = System.Url.getOrgDomainUrl().toExternalForm() + '/services/data/v64.0/ssot/document-processing/actions/extract-data';
        req.setEndpoint(endpoint);
        req.setMethod('POST');
        String accessToken = OAuthTokenUtil.getAccessToken();
        req.setHeader('Authorization', 'Bearer ' + accessToken);
        req.setHeader('Content-Type', 'application/json;charset=UTF-8');
		
        String mimeTypeData = 'application/pdf';
        if (contentDocLink[0].ContentDocument.FileExtension == 'jpg' || contentDocLink[0].ContentDocument.FileExtension == 'jpeg') {
            mimeTypeData = 'image/jpeg';
        }
        Map<String, Object> fileDetails = new Map<String, Object>{
            'mimeType' => mimeTypeData,
            'data' => fileDataAsBase64
        };

        Map<String, Object> requestBodyMap = new Map<String, Object>{
            'idpConfigurationIdOrName' => 'Invoice_Schema', //sutanu to update schema
            'files' => new List<Object>{ fileDetails }
        };

        String jsonBody = JSON.serialize(requestBodyMap, true);
        req.setBody(jsonBody);

        try {
            Http http = new Http();
            HttpResponse res = http.send(req);
            if (res.getStatusCode() == 200 || res.getStatusCode() == 202||res.getStatusCode() == 201) {
                Map<String, Object> outerJson = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                List<Object> dataList = (List<Object>) outerJson.get('data');
                Map<String, Object> firstData = (Map<String, Object>) dataList[0];
                String encodedJson = (String) firstData.get('data');
                String decodedJson = encodedJson
                    .replace('&quot;', '\u0022')
                    .replace('&amp;', '&')
                    .replace('&lt;', '<')
                    .replace('&gt;', '>')
                    .replace('&apos;', '\'');
                
                System.debug(decodedJson);
                results.add(decodedJson);
            } else {
                System.debug('Error! Status: ' + res.getStatus());
                System.debug('Status Code: ' + res.getStatusCode());
                System.debug('Response Body: ' + res.getBody());
            }
        } catch(System.CalloutException e) {
            System.debug('Callout failed: ' + e.getMessage());
        }
        
        return results;
    }
}