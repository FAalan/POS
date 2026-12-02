const fs = require('fs');
const path = require('path');

/**
 * Saves a base64 encoded image to the uploads folder.
 * If the input is already a file path, returns it.
 * @param {string} base64Str - The base64 encoded image string or existing path.
 * @returns {string|null} The relative URL of the saved image or null if invalid/empty.
 */
function saveBase64Image(base64Str) {
  if (!base64Str) return null;

  // If it's already a relative path or an external URL, just return it.
  if (base64Str.startsWith('/uploads/') || base64Str.startsWith('http://') || base64Str.startsWith('https://')) {
    return base64Str;
  }

  try {
    // Check if the string matches base64 pattern (with or without mime type)
    const matches = base64Str.match(/^data:image\/([A-Za-z\-+\/]+);base64,(.+)$/);
    let extension = 'png';
    let base64Data = base64Str;

    if (matches && matches.length === 3) {
      extension = matches[1];
      base64Data = matches[2];
    }

    // Convert extension if needed (e.g. jpeg -> jpg)
    if (extension === 'jpeg') extension = 'jpg';

    const buffer = Buffer.from(base64Data, 'base64');
    
    // Ensure uploads directory exists
    const uploadsDir = path.join(__dirname, '..', 'uploads');
    if (!fs.existsSync(uploadsDir)) {
      fs.mkdirSync(uploadsDir, { recursive: true });
    }

    const filename = `prod_${Date.now()}_${Math.floor(Math.random() * 10000)}.${extension}`;
    const filePath = path.join(uploadsDir, filename);

    fs.writeFileSync(filePath, buffer);

    return `/uploads/${filename}`;
  } catch (error) {
    console.error('Error decoding/saving base64 image:', error);
    return null;
  }
}

module.exports = {
  saveBase64Image
};
