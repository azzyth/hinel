import { validateContent } from '../src/content';

const errors = validateContent();

if (errors.length > 0) {
  console.error(`Konten tidak valid (${errors.length} masalah):`);
  for (const error of errors) {
    console.error(` - ${error}`);
  }
  process.exit(1);
}

console.log('Konten valid: skema dan referensi silang lolos.');
