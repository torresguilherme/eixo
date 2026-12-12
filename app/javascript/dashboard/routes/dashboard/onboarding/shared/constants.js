// `value` is what the account stores (and what enrichment fills in), so it stays
// stable; `labelKey` is the translated text shown in the form.
const OPTION_PREFIX = 'ONBOARDING_NEXT.OPTIONS';

export const COMPANY_SIZE_OPTIONS = [
  { value: '1-10', labelKey: `${OPTION_PREFIX}.COMPANY_SIZE.UP_TO_10` },
  { value: '11-50', labelKey: `${OPTION_PREFIX}.COMPANY_SIZE.UP_TO_50` },
  { value: '51-200', labelKey: `${OPTION_PREFIX}.COMPANY_SIZE.UP_TO_200` },
  { value: '201-500', labelKey: `${OPTION_PREFIX}.COMPANY_SIZE.UP_TO_500` },
  { value: '500+', labelKey: `${OPTION_PREFIX}.COMPANY_SIZE.OVER_500` },
];

export const INDUSTRY_OPTIONS = [
  {
    value: 'Retail & E-commerce',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.RETAIL`,
  },
  {
    value: 'Professional Services & Agencies',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.SERVICES`,
  },
  { value: 'Healthcare', labelKey: `${OPTION_PREFIX}.INDUSTRY.HEALTHCARE` },
  {
    value: 'Beauty & Wellness',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.BEAUTY`,
  },
  { value: 'Education', labelKey: `${OPTION_PREFIX}.INDUSTRY.EDUCATION` },
  {
    value: 'Real Estate & PropTech',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.REAL_ESTATE`,
  },
  {
    value: 'Automotive & Transportation',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.AUTOMOTIVE`,
  },
  {
    value: 'Agriculture & Food',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.FOOD`,
  },
  {
    value: 'Hospitality & Tourism',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.HOSPITALITY`,
  },
  {
    value: 'Construction & Built Environment',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.CONSTRUCTION`,
  },
  { value: 'Finance', labelKey: `${OPTION_PREFIX}.INDUSTRY.FINANCE` },
  {
    value: 'Legal & Compliance',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.LEGAL`,
  },
  { value: 'Technology', labelKey: `${OPTION_PREFIX}.INDUSTRY.TECHNOLOGY` },
  {
    value: 'Industrial & Energy',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.INDUSTRIAL`,
  },
  {
    value: 'Logistics & Supply Chain',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.LOGISTICS`,
  },
  {
    value: 'Luxury & Fashion',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.FASHION`,
  },
  {
    value: 'Lifestyle & Leisure',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.LEISURE`,
  },
  { value: 'Sports', labelKey: `${OPTION_PREFIX}.INDUSTRY.SPORTS` },
  {
    value: 'Entertainment',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.ENTERTAINMENT`,
  },
  { value: 'News & Media', labelKey: `${OPTION_PREFIX}.INDUSTRY.MEDIA` },
  {
    value: 'Telecommunications',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.TELECOM`,
  },
  {
    value: 'Consumer Packaged Goods (CPG)',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.CONSUMER_GOODS`,
  },
  {
    value: 'Chemicals & Materials',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.CHEMICALS`,
  },
  {
    value: 'Aerospace & Defense',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.AEROSPACE`,
  },
  {
    value: 'Government & Nonprofit',
    labelKey: `${OPTION_PREFIX}.INDUSTRY.GOVERNMENT`,
  },
  { value: 'Other', labelKey: `${OPTION_PREFIX}.INDUSTRY.OTHER` },
];

export const REFERRAL_SOURCE_OPTIONS = [
  { value: 'google', labelKey: `${OPTION_PREFIX}.REFERRAL_SOURCE.GOOGLE` },
  {
    value: 'instagram',
    labelKey: `${OPTION_PREFIX}.REFERRAL_SOURCE.INSTAGRAM`,
  },
  { value: 'youtube', labelKey: `${OPTION_PREFIX}.REFERRAL_SOURCE.YOUTUBE` },
  { value: 'friend', labelKey: `${OPTION_PREFIX}.REFERRAL_SOURCE.FRIEND` },
  { value: 'linkedin', labelKey: `${OPTION_PREFIX}.REFERRAL_SOURCE.LINKEDIN` },
  { value: 'blog', labelKey: `${OPTION_PREFIX}.REFERRAL_SOURCE.BLOG` },
  { value: 'other', labelKey: `${OPTION_PREFIX}.REFERRAL_SOURCE.OTHER` },
];

export const USER_ROLE_OPTIONS = [
  { value: 'founder', labelKey: `${OPTION_PREFIX}.USER_ROLE.FOUNDER` },
  { value: 'manager', labelKey: `${OPTION_PREFIX}.USER_ROLE.MANAGER` },
  { value: 'sales', labelKey: `${OPTION_PREFIX}.USER_ROLE.SALES` },
  { value: 'support_lead', labelKey: `${OPTION_PREFIX}.USER_ROLE.SUPPORT` },
  { value: 'marketing', labelKey: `${OPTION_PREFIX}.USER_ROLE.MARKETING` },
  { value: 'finance', labelKey: `${OPTION_PREFIX}.USER_ROLE.FINANCE` },
  { value: 'other', labelKey: `${OPTION_PREFIX}.USER_ROLE.OTHER` },
];
