import {
  buildDealCreateParams,
  buildDealUpdateParams,
  buildPipelineParams,
  buildPipelineStageParams,
  buildMoveParams,
  buildCloseParams,
  buildReopenParams,
} from '../dealPayload';

describe('crm dealPayload', () => {
  describe('buildDealCreateParams', () => {
    it('coerces values and includes the pipeline, stage and relations', () => {
      const params = buildDealCreateParams({
        name: 'Acme renewal',
        value: '1500.5',
        pipelineId: 1,
        pipelineStageId: 2,
        contactId: null,
        companyId: 3,
        source: '',
      });

      expect(params).toEqual({
        deal: {
          name: 'Acme renewal',
          value: '1500.50',
          currency: null,
          probability: null,
          expected_close_date: null,
          source: null,
          pipeline_id: 1,
          pipeline_stage_id: 2,
          contact_id: null,
          company_id: 3,
        },
      });
    });

    it('defaults an empty value to zero and omits untouched relations', () => {
      const params = buildDealCreateParams({
        name: 'No value',
        value: '',
        pipelineId: 1,
        pipelineStageId: 2,
      });

      expect(params.deal.value).toBe('0');
      expect(params.deal).not.toHaveProperty('assignee_id');
      expect(params.deal).not.toHaveProperty('contact_id');
    });
  });

  describe('buildDealUpdateParams', () => {
    it('updates custom attributes without writing blank commercial fields', () => {
      expect(
        buildDealUpdateParams({ customAttributes: { renewal: false } })
      ).toEqual({
        deal: { custom_attributes: { renewal: false } },
      });
    });

    it('never sends pipeline, stage or status', () => {
      const params = buildDealUpdateParams({
        name: 'Edited',
        value: 50,
        pipelineId: 1,
        pipelineStageId: 2,
        status: 'won',
      });

      expect(params.deal).toEqual({
        name: 'Edited',
        value: '50.00',
        currency: null,
        probability: null,
        expected_close_date: null,
        source: null,
      });
      expect(params.deal).not.toHaveProperty('pipeline_id');
      expect(params.deal).not.toHaveProperty('status');
    });
  });

  describe('buildPipelineParams', () => {
    it('maps the pipeline fields and defaults the description', () => {
      expect(buildPipelineParams({ name: 'Sales', isDefault: true })).toEqual({
        pipeline: {
          name: 'Sales',
          description: null,
          is_default: true,
        },
      });
    });

    it('only includes position when provided', () => {
      expect(buildPipelineParams({ name: 'Sales', position: '2' })).toEqual({
        pipeline: {
          name: 'Sales',
          description: null,
          is_default: false,
          position: 2,
        },
      });
    });
  });

  describe('buildPipelineStageParams', () => {
    it('maps the stage fields', () => {
      expect(
        buildPipelineStageParams({
          name: 'Qualifying',
          stageType: 'open',
          probability: '20',
          color: '#fff',
        })
      ).toEqual({
        pipeline_stage: {
          name: 'Qualifying',
          stage_type: 'open',
          probability: 20,
          color: '#fff',
        },
      });
    });
  });

  describe('move/close/reopen params', () => {
    it('builds move params and drops empty note/reason', () => {
      expect(buildMoveParams({ pipelineStageId: 7 })).toEqual({
        pipeline_stage_id: 7,
      });
      expect(
        buildMoveParams({ pipelineStageId: 7, note: 'n', lostReasonId: 3 })
      ).toEqual({
        pipeline_stage_id: 7,
        note: 'n',
        lost_reason_id: 3,
      });
    });

    it('builds close params', () => {
      expect(
        buildCloseParams({ status: 'lost', note: 'price', lostReasonId: 3 })
      ).toEqual({ status: 'lost', note: 'price', lost_reason_id: 3 });
      expect(buildCloseParams({ status: 'won' })).toEqual({ status: 'won' });
    });

    it('builds reopen params', () => {
      expect(buildReopenParams({})).toEqual({});
      expect(buildReopenParams({ pipelineStageId: 4 })).toEqual({
        pipeline_stage_id: 4,
      });
    });
  });
});
