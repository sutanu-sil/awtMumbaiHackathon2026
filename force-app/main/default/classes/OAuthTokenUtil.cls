public class OAuthTokenUtil {
    public static String getAccessToken() {
        // Replace with your actual values or retrieve from Named Credential/Custom Setting
        String clientId = '3MVG9JJwBBbcN47JHqS50OTzSwegf2T6xDz7BVOugMKivFCftqz8feE5CwjT._g_OC3Jm6mQevUMlxHfyv8qj';
        String clientSecret = 'E505F4510A3382B40440DA968F834FFD40C0DCFA79AC8D620C9368D9DD2F419F';
        String username = 'documentagent@ai.hackathon26';
        String password = 'docagent';

        HttpRequest req = new HttpRequest();
        req.setEndpoint('https://login.salesforce.com/services/oauth2/token');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        String body = 'grant_type=password'
            + '&client_id=' + EncodingUtil.urlEncode(clientId, 'UTF-8')
            + '&client_secret=' + EncodingUtil.urlEncode(clientSecret, 'UTF-8')
            + '&username=' + EncodingUtil.urlEncode(username, 'UTF-8')
            + '&password=' + EncodingUtil.urlEncode(password, 'UTF-8');
        req.setBody(body);

        Http http = new Http();
        HttpResponse res = http.send(req);

        if (res.getStatusCode() == 200) {
            Map<String, Object> result = (Map<String, Object>)JSON.deserializeUntyped(res.getBody());
            system.debug('result'+result);
            return (String)result.get('access_token');
        } else {
            System.debug('OAuth error: ' + res.getBody());
            return null;
        }
    }
}