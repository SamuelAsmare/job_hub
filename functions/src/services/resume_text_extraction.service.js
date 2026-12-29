const { HttpError } = require('../middleware/error.middleware');
const { MAX_RESUME_LENGTH } = require('../validators/resume_review.validator');

function checkDocxArchive(buffer) {
  return new Promise((resolve, reject) => {
    require('yauzl').fromBuffer(buffer, { lazyEntries: true }, (error, zip) => {
      if (error) return reject(error);
      let total = 0;
      let entries = 0;
      let hasDocument = false;
      zip.on('error', reject);
      zip.on('entry', (entry) => {
        total += entry.uncompressedSize;
        entries++;
        if (total > 20 * 1024 * 1024 || entries > 1000) {
          zip.close();
          return reject(new Error('Archive too large'));
        }
        if (entry.fileName === 'word/document.xml') hasDocument = true;
        zip.readEntry();
      });
      zip.on('end', () => hasDocument ? resolve() : reject(new Error('Invalid DOCX')));
      zip.readEntry();
    });
  });
}

async function extractResumeText(document) {
  const buffer = Buffer.from(document.base64, 'base64');
  let text;
  try {
    if (document.type === 'pdf') {
      if (buffer.subarray(0, 5).toString() !== '%PDF-') throw new Error('Invalid PDF');
      const { PDFParse } = require('pdf-parse');
      const parser = new PDFParse({ data: buffer });
      try {
        const info = await parser.getInfo();
        if (info.total > 30) throw new Error('Too many pages');
        text = (await parser.getText()).text;
      } finally {
        await parser.destroy();
      }
    } else {
      await checkDocxArchive(buffer);
      text = (await require('mammoth').extractRawText({ buffer })).value;
    }
  } catch {
    throw new HttpError(422, 'DOCUMENT_EXTRACTION_FAILED',
      'Could not read this document. Use a text-based PDF or DOCX, or paste your resume text.');
  }
  if (!text?.trim() || text.length > MAX_RESUME_LENGTH) {
    throw new HttpError(422, 'INVALID_RESUME_TEXT',
      'Resume text must be readable and at most 25,000 characters. You can paste a shorter version.');
  }
  return text.trim();
}

module.exports = { extractResumeText };
