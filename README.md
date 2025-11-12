# 🌾 Climate-Indexed Crop Insurance Smart Contract

A blockchain-based crop insurance solution that automatically pays smallholder farmers when weather conditions trigger policy payouts based on oracle-reported drought/rainfall thresholds.

## 🌟 Features

- **🌧️ Weather-Based Triggers**: Automatic payouts based on rainfall and temperature thresholds
- **📊 Oracle Integration**: Trusted weather data reporting system
- **💰 Automatic Claims**: No manual claim processing required
- **🚜 Farmer-Friendly**: Simple policy creation and management
- **🔒 Secure**: Smart contract handles all transactions transparently

## 🏗️ Contract Architecture

The contract manages:
- **Policy Creation**: Farmers create insurance policies with custom parameters
- **Premium Collection**: Automatic premium payment upon policy creation  
- **Weather Data**: Oracle-reported rainfall and temperature data
- **Automatic Payouts**: Claims processing based on weather thresholds
- **Fund Management**: Contract balance and withdrawal functions

## 📋 Usage Instructions

### For Farmers 🚜

#### Create a Policy
```clarity
(contract-call? .climate-indexed-crop-insurance create-policy
  u10000    ;; coverage amount (10,000 µSTX)
  u1000     ;; premium (1,000 µSTX)
  u1440     ;; duration in blocks (~10 days)
  u50       ;; rainfall threshold (below 50mm triggers payout)
  u35       ;; temperature threshold (above 35°C triggers payout)
)
```

#### Claim Payout
```clarity
(contract-call? .climate-indexed-crop-insurance claim-payout u1) ;; policy ID
```

#### Check Policy Status
```clarity
(contract-call? .climate-indexed-crop-insurance get-policy u1)
(contract-call? .climate-indexed-crop-insurance is-policy-active u1)
```

### For Oracles 📡

#### Report Weather Data
```clarity
(contract-call? .climate-indexed-crop-insurance report-weather
  u45    ;; rainfall in mm
  u38    ;; temperature in °C
)
```

### For Contract Owner 👨‍💼

#### Set Oracle Address
```clarity
(contract-call? .climate-indexed-crop-insurance set-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Fund Contract
```clarity
(contract-call? .climate-indexed-crop-insurance fund-contract)
```

#### Withdraw Funds
```clarity
(contract-call? .climate-indexed-crop-insurance withdraw-funds u5000)
```

## 🎯 Payout Logic

The contract calculates payouts based on weather severity:

- **🌡️ Temperature Only**: 50% of coverage (temperature > threshold)
- **🌧️ Rainfall Only**: 75% of coverage (rainfall < threshold)  
- **🔥 Both Conditions**: 100% of coverage (both thresholds triggered)

## 🔍 Read-Only Functions

```clarity
;; Get policy count
(contract-call? .climate-indexed-crop-insurance get-policy-count)

;; Get oracle address
(contract-call? .climate-indexed-crop-insurance get-oracle)

;; Get contract balance
(contract-call? .climate-indexed-crop-insurance get-contract-balance)

;; Estimate payout for conditions
(contract-call? .climate-indexed-crop-insurance estimate-payout u1 u45 u38)

;; Get weather data for block
(contract-call? .climate-indexed-crop-insurance get-weather u12345)
```

## 🚀 Deployment

1. **Initialize Clarinet Project**
   ```bash
   clarinet new climate-crop-insurance
   cd climate-crop-insurance
   ```

2. **Deploy Contract**
   ```bash
   clarinet deploy
   ```

3. **Set Up Oracle**
   - Deploy with contract owner account
   - Call `set-oracle` with trusted weather data provider address

4. **Fund Contract**
   - Transfer STX to contract for payouts
   - Call `fund-contract` or transfer directly

## 💡 Example Workflow

1. **🌱 Farmer creates policy** paying 1,000 µSTX premium for 10,000 µSTX coverage
2. **📊 Oracle reports weather** during policy period  
3. **⚡ Conditions trigger payout** (e.g., rainfall < 50mm)
4. **💸 Farmer claims automatic payout** receiving 7,500 µSTX (75% coverage)

## 🛡️ Error Codes

- `u100`: Owner only function
- `u101`: Policy not found
- `u102`: Insufficient funds  
- `u103`: Policy expired
- `u104`: Already claimed
- `u105`: Threshold not met
- `u106`: Invalid oracle

## 🤝 Contributing

This smart contract provides a foundation for climate-indexed insurance. Contributions welcome for features like:

- Multiple oracle support
- Historical weather data analysis
- Dynamic pricing models
- Regional weather variations

---

*Built with ❤️ for smallholder farmers using Stacks blockchain and Clarity smart contracts* 🌍
