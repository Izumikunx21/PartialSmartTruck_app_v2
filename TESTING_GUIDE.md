# 🧪 FleetLink Testing Guide - Option A

## ✅ Complete Testing Checklist

### **PHASE 1: Firebase Data Setup** (15 min)
Goal: Create test data to verify system works

#### Step 1.1: Create 3 Test Trucks
Go to Firebase Console → bookings collection and create 3 documents:

**Truck 1: Maria (CLOSEST - will be assigned)**
```json
Collection: trucks
Document ID: truck_maria_001
{
  "driverName": "Maria Santos",
  "latitude": 8.2420,
  "longitude": 125.3510,
  "status": "available",
  "type": "Small Truck",
  "lastUpdated": (server timestamp)
}
```

**Truck 2: Pedro**
```json
Collection: trucks
Document ID: truck_pedro_002
{
  "driverName": "Pedro Reyes",
  "latitude": 8.2800,
  "longitude": 125.4000,
  "status": "available",
  "type": "Medium Truck",
  "lastUpdated": (server timestamp)
}
```

**Truck 3: Jose (FARTHEST)**
```json
Collection: trucks
Document ID: truck_jose_003
{
  "driverName": "Jose Ramos",
  "latitude": 8.5000,
  "longitude": 125.6000,
  "status": "available",
  "type": "Small Truck",
  "lastUpdated": (server timestamp)
}
```

✅ **Check:** All 3 trucks appear in Firebase

---

### **PHASE 2: Test Automated Dispatch** (20 min)
Goal: Verify system auto-assigns nearest truck

#### Step 2.1: Open App → BookTruckScreen
- Tap "Book a Truck"
- Fill in:
  - **Pickup:** SM City Butuan
  - **Destination:** Butuan Port
  - **Truck Type:** Small Truck ⭐ (Important!)
  - **Date/Time:** Any future time
  
#### Step 2.2: View Route Preview
- Check if orange route appears on map
- Should show accurate line (not straight)
- ✅ OSRM route is working

#### Step 2.3: Proceed to Payment
- Tap "Proceed to Payment"
- Verify price calculation
- Tap "Confirm Payment"
- Wait 2-3 seconds

#### Step 2.4: Check Auto-Dispatch
- System should find nearest truck
- **Expected:** Maria (closest Small Truck)
- ✅ Go to Firebase → bookings collection
- Find new booking:
  - `status` = `truck_assigned`
  - `assignedTruck` = `truck_maria_001`
  - `pickupLat`, `pickupLng`, `destinationLat`, `destinationLng` stored ✅

---

### **PHASE 3: Test Map Screen** (10 min)
Goal: Verify routes and markers display correctly

#### Step 3.1: Open MapScreen
- App → Map (or bottom navigation)
- Wait for map to load (show blue dot = your location)

#### Step 3.2: Check Truck Marker
- ✅ Red marker: "Maria Santos"
- ✅ Location: ~8.2420, 125.3510

#### Step 3.3: Check Orange Route
- ✅ Orange line: SM City Butuan → Butuan Port
- ✅ Route follows roads (not straight line)
- ✅ Shows actual distance based on roads

#### Step 3.4: Verify Debug Button
- Green (+) button in bottom right
- **Optional:** Test button if you want test data

---

### **PHASE 4: Test Driver Dashboard** (15 min)
Goal: Verify driver can see bookings and start delivery

#### Step 4.1: Go to Driver Dashboard
- App → Driver Dashboard (add to navigation if needed)
- Or: `const DriverDashboard()`

#### Step 4.2: Select Truck
- Dropdown: Select "Maria Santos (truck_maria_001)"

#### Step 4.3: See Assigned Bookings
- ✅ Should show 1 booking card:
  - 📍 SM City Butuan → Butuan Port
  - 📏 ~15km | 💰 ₱500 (example)
  - Status: truck_assigned

#### Step 4.4: Start Simulated Delivery
- Tap "🎬 Start Simulated Delivery"
- Notification: "🎬 Truck moving... Watch on map screen!"

#### Step 4.5: Watch Real-Time Movement
- **Go back to MapScreen**
- Watch red truck marker move along orange route
- Should move every 2 seconds
- Takes ~20 steps to reach destination (40 seconds total)

#### Step 4.6: Verify Completion
- When truck reaches destination:
  - Marker stops at Butuan Port
  - Status changes to completed
  - Booking disappears from driver's view

---

## 📊 Expected Results Summary

| Test | Expected | Status |
|------|----------|--------|
| Create 3 trucks | All visible in Firebase | ✅ or ❌ |
| Book order | Auto-assigns Maria | ✅ or ❌ |
| MapScreen routes | Orange line visible | ✅ or ❌ |
| Truck marker | Red marker shows | ✅ or ❌ |
| Driver Dashboard | See booking | ✅ or ❌ |
| Start delivery | Marker moves | ✅ or ❌ |
| Full completion | Route complete | ✅ or ❌ |

---

## 🐛 Troubleshooting

### Orange route NOT showing?
- Check: Booking has `pickupLat`, `pickupLng`, `destinationLat`, `destinationLng`
- Check: Booking status = `truck_assigned`
- Check: Console for "🛣️ Fetching OSRM route" message

### Truck marker NOT showing?
- Check: Truck `latitude` and `longitude` not 0
- Check: Truck status in one of: `['active', 'assigned']`
- Check: Console for truck position debug messages

### Route not accurate (straight line)?
- Likely OSRM API issue
- Check internet connection
- Check coordinates are valid (not 0,0)

### Simulated movement not working?
- Check: DriverDashboard can find booking
- Check: Start button triggers correctly
- Check: Look at console logs

---

## ✅ Success Criteria

If ALL of these work, you're ready:

```
✅ Automated dispatch finds nearest truck (Maria)
✅ MapScreen shows orange OSRM route
✅ Red truck marker displays driver name
✅ Driver Dashboard lists assigned bookings
✅ Simulated movement plays smoothly
✅ Real-time updates work (marker moves)
✅ System completes delivery flow
```

---

## 📝 When You're Done Testing

### If ALL works ✅
→ Document findings
→ Plan next phase (notifications?)
→ Proceed with confidence

### If something fails ❌
→ Check debug logs in console
→ Verify Firebase data
→ Check Firestore security rules
→ Ask for help with specific issue

---

## 🎯 Next Steps After Testing

**Once everything works, you can:**
1. Add more realistic test data
2. Test with actual locations
3. Plan real driver integration
4. Add push notifications
5. Deploy to staging

---

## 📞 Questions?

If any step fails, provide:
1. Screenshot of issue
2. Firebase data (verify document exists)
3. Console error messages
4. What screen you're on

Good luck! 🚀
