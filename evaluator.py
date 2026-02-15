import cv2
import numpy as np
import matplotlib.pyplot as plt
from imutils import contours as imutils_contours

# --- CONFIGURATION ---
ANSWER_KEY = {
    1: 'c', 2: 'a', 3: 'b', 4: 'd', 5: 'b',
    6: 'a', 7: 'c', 8: 'd', 9: 'a', 10: 'b'
}
OPTIONS = ['a', 'b', 'c', 'd']

def order_points(pts):
    rect = np.zeros((4, 2), dtype="float32")
    s = pts.sum(axis=1)
    rect[0] = pts[np.argmin(s)]
    rect[2] = pts[np.argmax(s)]
    diff = np.diff(pts, axis=1)
    rect[1] = pts[np.argmin(diff)]
    rect[3] = pts[np.argmax(diff)]
    return rect

def four_point_transform_A4(image, pts):
    rect = order_points(pts)
    width, height = 1000, 1414 # High-res A4
    dst = np.array([
        [0, 0],
        [width - 1, 0],
        [width - 1, height - 1],
        [0, height - 1]], dtype="float32")
    M = cv2.getPerspectiveTransform(rect, dst)
    return cv2.warpPerspective(image, M, (width, height))

def get_contours_adaptive(roi_gray):
    # Adaptive Thresholding
    thresh = cv2.adaptiveThreshold(roi_gray, 255,
        cv2.ADAPTIVE_THRESH_GAUSSIAN_C, cv2.THRESH_BINARY_INV, 51, 10)

    cnts, _ = cv2.findContours(thresh.copy(), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    bubbles = []

    for c in cnts:
        (x, y, w, h) = cv2.boundingRect(c)
        ar = w / float(h)
        area = cv2.contourArea(c)
        perimeter = cv2.arcLength(c, True)
        if perimeter == 0: continue
        circularity = 4 * np.pi * (area / (perimeter * perimeter))

        # Filter Logic (Width adjusted for potential slight size diff in roll section)
        if w >= 16 and w <= 50 and h >= 16 and h <= 50 and 0.7 <= ar <= 1.3 and circularity > 0.6:
            bubbles.append(c)

    return bubbles, thresh

# --- MAIN PIPELINE ---
image_path = '/content/WhatsApp Image 2026-02-01 at 9.27.42 PM.jpeg' # Update path if needed
image = cv2.imread(image_path)
if image is None: raise ValueError("Image not found")

gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
blurred = cv2.GaussianBlur(gray, (5, 5), 0)
edged = cv2.Canny(blurred, 75, 200)

# Find Document Corners
cnts, _ = cv2.findContours(edged.copy(), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
docCnt = None
if len(cnts) > 0:
    cnts = sorted(cnts, key=cv2.contourArea, reverse=True)
    for c in cnts:
        peri = cv2.arcLength(c, True)
        approx = cv2.approxPolyDP(c, 0.02 * peri, True)
        if len(approx) == 4:
            docCnt = approx
            break

if docCnt is None:
    print("WARNING: Border detection failed. Using original image.")
    warped_gray = gray
    warped_color = image
else:
    warped_gray = four_point_transform_A4(gray, docCnt.reshape(4, 2))
    warped_color = four_point_transform_A4(image, docCnt.reshape(4, 2))

h, w = warped_gray.shape

# ==========================================
# 1. ROLL NUMBER DETECTION LOGIC
# ==========================================
# ROI estimate: Top-Left quadrant. 
# y: 5% to 30% of page height, x: 4% to 25% of page width
roll_roi_coords = (int(h*0.05), int(h*0.30), int(w*0.04), int(w*0.25))
y1, y2, x1, x2 = roll_roi_coords
roll_gray = warped_gray[y1:y2, x1:x2]
roll_color = warped_color[y1:y2, x1:x2]

# Get bubbles
roll_bubbles, roll_thresh = get_contours_adaptive(roll_gray)

detected_roll = ""

if len(roll_bubbles) > 0:
    # A. Sort all bubbles Left-to-Right to separate the columns
    roll_bubbles = imutils_contours.sort_contours(roll_bubbles, method="left-to-right")[0]
    
    # B. Group bubbles into columns based on X-coordinate
    # We expect 3 columns. We cluster them by checking x-distance jumps.
    columns = []
    current_col = [roll_bubbles[0]]
    
    for i in range(1, len(roll_bubbles)):
        prev_x, _, _, _ = cv2.boundingRect(current_col[-1])
        curr_x, _, _, _ = cv2.boundingRect(roll_bubbles[i])
        
        # If the jump in X is significant (>20px), it's a new column
        if abs(curr_x - prev_x) > 20:
            columns.append(current_col)
            current_col = [roll_bubbles[i]]
        else:
            current_col.append(roll_bubbles[i])
    columns.append(current_col) # Append the last column

    # C. Process each column to find the digit
    for col_bubbles in columns:
        # Sort Top-to-Bottom to ensure index 0 is '0', index 9 is '9'
        col_bubbles = imutils_contours.sort_contours(col_bubbles, method="top-to-bottom")[0]
        
        pixels = []
        for c in col_bubbles:
            mask = np.zeros(roll_thresh.shape, dtype="uint8")
            cv2.drawContours(mask, [c], -1, 255, -1)
            mask = cv2.bitwise_and(roll_thresh, roll_thresh, mask=mask)
            pixels.append(cv2.countNonZero(mask))
        
        # The index with max pixels corresponds to the digit (0-9)
        best_idx = np.argmax(pixels)
        
        # Determine digit based on row index (assuming 10 rows: 0-9)
        # Note: If detection missed a bubble, this index might be offset.
        # Ideally len(col_bubbles) should be 10.
        if len(col_bubbles) == 10:
            digit = best_idx 
        else:
            # Fallback if rows are missing: map based on relative Y position?
            # For now, we trust the index if bubbles are sorted correctly.
            digit = best_idx 

        detected_roll += str(digit)
        
        # Draw Green Box on detected digit
        (bx, by, bw, bh) = cv2.boundingRect(col_bubbles[best_idx])
        cv2.rectangle(roll_color, (bx, by), (bx+bw, by+bh), (0, 255, 0), 2)

    # Paste the processed ROI back onto the main image
    warped_color[y1:y2, x1:x2] = roll_color

# ==========================================
# 2. ANSWER KEY DETECTION (Original Logic)
# ==========================================
detected_answers = {}
roi_definitions = [
    {"name": "Left",  "coords": (int(h*0.35), int(h*0.80), int(w*0.08), int(w*0.48)), "start_q": 1},
    {"name": "Right", "coords": (int(h*0.35), int(h*0.80), int(w*0.55), int(w*0.95)), "start_q": 6}
]

for roi_data in roi_definitions:
    y1, y2, x1, x2 = roi_data["coords"]
    roi_gray = warped_gray[y1:y2, x1:x2]
    roi_color = warped_color[y1:y2, x1:x2]
    
    bubbles, roi_thresh = get_contours_adaptive(roi_gray)
    
    if len(bubbles) > 0:
        bubbles = imutils_contours.sort_contours(bubbles, method="top-to-bottom")[0]
        rows = []
        current_row = [bubbles[0]]
        for c in bubbles[1:]:
            (_, by, _, _) = cv2.boundingRect(c)
            (_, last_y, _, _) = cv2.boundingRect(current_row[-1])
            if abs(by - last_y) < 20:
                current_row.append(c)
            else:
                rows.append(current_row)
                current_row = [c]
        rows.append(current_row)
        
        q_idx = roi_data["start_q"]
        for row in rows:
            row = imutils_contours.sort_contours(row, method="left-to-right")[0]
            if len(row) > 4: row = sorted(row, key=cv2.contourArea, reverse=True)[:4]
            if len(row) < 4: 
                q_idx += 1
                continue # Skip broken rows

            row = imutils_contours.sort_contours(row, method="left-to-right")[0] # Re-sort after filtering
            
            pixels = []
            for c in row:
                mask = np.zeros(roi_thresh.shape, dtype="uint8")
                cv2.drawContours(mask, [c], -1, 255, -1)
                mask = cv2.bitwise_and(roi_thresh, roi_thresh, mask=mask)
                pixels.append(cv2.countNonZero(mask))
            
            best_idx = np.argmax(pixels)
            detected_char = OPTIONS[best_idx]
            detected_answers[q_idx] = detected_char
            
            c_marked = row[best_idx]
            (bx, by, bw, bh) = cv2.boundingRect(c_marked)
            color = (0, 255, 0) if detected_char == ANSWER_KEY.get(q_idx) else (0, 0, 255)
            cv2.rectangle(roi_color, (bx, by), (bx+bw, by+bh), color, 2)
            q_idx += 1
            
    warped_color[y1:y2, x1:x2] = roi_color

# --- SCORING & OUTPUT ---
score = 0
print(f"DETECTED ROLL NUMBER: {detected_roll}")
print("-" * 30)
print(f"{'Q#':<4} | {'Detected':<8} | {'Key':<4} | {'Result'}")
print("-" * 30)
for q in range(1, 11):
    student_ans = detected_answers.get(q, '-')
    correct_ans = ANSWER_KEY.get(q, '?')
    status = "✅" if student_ans == correct_ans else "❌"
    if student_ans == correct_ans: score += 1
    print(f"{q:<4} | {student_ans:<8} | {correct_ans:<4} | {status}")

print("-" * 30)
print(f"FINAL SCORE: {score}/10")

cv2.imwrite("graded_sheet_with_roll.jpg", warped_color)
plt.figure(figsize=(10, 14))
plt.imshow(cv2.cvtColor(warped_color, cv2.COLOR_BGR2RGB))
plt.axis('off')
plt.title(f"Roll: {detected_roll} | Score: {score}/10")
plt.show()