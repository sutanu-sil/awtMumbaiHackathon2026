public without sharing class emiCalculator {
    public class Request {
        @InvocableVariable(required=true)
        public Decimal loanAmount;
        @InvocableVariable(required=true)
        public Integer currentTenureMonths;
        @InvocableVariable(required=true)
        public Decimal annualInterestRate; // e.g., 10.5 for 10.5%
        @InvocableVariable
        public Integer monthsElapsed; // Optional: months already paid
    }

    public class SimulationResult {
        @InvocableVariable
        public String optionLabel;
        @InvocableVariable
        public Decimal newEMI;
        @InvocableVariable
        public Integer newTenureMonths;
        @InvocableVariable
        public Decimal approxInterestImpact;
        @InvocableVariable
        public String notes;
    }

    @InvocableMethod(label='Simulate Loan Restructuring Options')
    public static List<SimulationResult> simulate(List<Request> requests) {
        List<SimulationResult> results = new List<SimulationResult>();
        for (Request req : requests) {
            // Option 1: Extend tenure by 12 months
            results.add(simulateOption(req, 12, 0, 'Extend tenure by 12 months'));

            // Option 2: Extend tenure by 24 months
            results.add(simulateOption(req, 24, 0, 'Extend tenure by 24 months'));

            // Option 3: 3-month moratorium
            results.add(simulateOption(req, 0, 3, '3-month moratorium (EMI = 0 for 3 months)'));
        }
        return results;
    }

    private static SimulationResult simulateOption(Request req, Integer extraMonths, Integer moratoriumMonths, String label) {
        Decimal principal = req.loanAmount;
        Integer tenure = req.currentTenureMonths + extraMonths + moratoriumMonths;
        Decimal rate = req.annualInterestRate / 12 / 100; // Monthly interest rate

        // If moratorium, interest accrues for moratorium period, then tenure is extended
        Decimal accruedInterest = 0;
        if (moratoriumMonths > 0) {
            // Simple interest for moratorium period (approximation)
            accruedInterest = principal * rate * moratoriumMonths;
            principal += accruedInterest;
        }

        // EMI formula: [P x R x (1+R)^N] / [(1+R)^N-1]
        Decimal emi = 0;
        if (rate > 0 && tenure > 0) {
            Decimal pow = (Decimal)Math.pow((1 + (Double)rate), (Double)tenure);
            emi = (principal * rate * pow) / (pow - 1);
        }

        // Total interest over new tenure
        Decimal totalPayment = emi * tenure;
        Decimal totalInterest = totalPayment - req.loanAmount;

        // Interest impact: difference from original schedule
        Decimal origPow = (Decimal)Math.pow((1 + (Double)rate), (Double)req.currentTenureMonths);
        Decimal origEMI = (req.loanAmount * rate * origPow) / (origPow - 1);
        Decimal origTotalPayment = origEMI * req.currentTenureMonths;
        Decimal origTotalInterest = origTotalPayment - req.loanAmount;
        Decimal interestImpact = totalInterest - origTotalInterest;

        String notes = '';
        if (moratoriumMonths > 0) {
            notes = 'EMI waived for 3 months. Accrued interest is added to principal, increasing future EMIs and total interest.';
        } else {
            notes = 'Tenure extended by ' + extraMonths + ' months.';
        }

        SimulationResult res = new SimulationResult();
        res.optionLabel = label;
        res.newEMI = emi.setScale(2);
        res.newTenureMonths = tenure;
        res.approxInterestImpact = interestImpact.setScale(2);
        res.notes = notes;
        return res;
    }
}