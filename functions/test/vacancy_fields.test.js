const { test } = require('node:test');
const assert = require('node:assert/strict');
const { validateCreateVacancy, validateUpdateVacancy } = require('../src/validators/employers.validator');

const valid = () => ({
  title: 'Developer', companyName: 'Acme', location: 'Addis Ababa',
  description: 'Build apps', requirements: ['Dart'], employmentType: 'Full-time',
  experienceLevel: 'Entry-level', workMode: 'Hybrid', skills: [' Dart ', 'Git'],
  deadline: new Date(Date.now() + 86400000).toISOString(),
});

test('vacancy requires a future deadline, experience, work mode and skills', () => {
  for (const patch of [
    { deadline: null }, { deadline: new Date(0).toISOString() },
    { experienceLevel: 'Unknown' }, { workMode: 'Unknown' }, { skills: [] },
  ]) {
    assert.throws(() => validateCreateVacancy({ ...valid(), ...patch }), { status: 422 });
  }
  const result = validateCreateVacancy(valid());
  assert.deepEqual(result.skills, ['Dart', 'Git']);
  assert.equal(result.workMode, 'Hybrid');
  assert.throws(() => validateUpdateVacancy({ deadline: null }), { status: 422 });
});
