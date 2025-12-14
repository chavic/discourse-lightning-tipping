import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import Form from "discourse/components/form";
import withEventValue from "discourse/helpers/with-event-value";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { i18n } from "discourse-i18n";
import { RECEIVER_CUSTOM_FIELD } from "../lib/breez-constants";

/**
 * User preferences section that lets the poster set their Breez receiver.
 */
export default class BreezTipPreferences extends Component {
  @service currentUser;

  /**
   * Receiver string entered by the user.
   *
   * @type {string}
   */
  @tracked receiver = "";

  /**
   * Whether the save request is in-flight.
   *
   * @type {boolean}
   */
  @tracked saving = false;

  /**
   * Whether the last save attempt succeeded.
   *
   * @type {boolean}
   */
  @tracked saved = false;

  constructor() {
    super(...arguments);
    this.receiver =
      this.currentUser?.breez_tip_receiver ||
      this.args.outletArgs?.model?.custom_fields?.[RECEIVER_CUSTOM_FIELD] ||
      "";
  }

  get formData() {
    return { receiver: this.receiver };
  }

  /**
   * Validates the receiver string before submitting.
   *
   * @param {object} data
   * @param {{ addError: (field: string, error: { title: string, message: string }) => void }} helpers
   */
  @action
  validate(data, { addError }) {
    const trimmed = (data.receiver || "").trim();

    if (trimmed.length > 200) {
      addError("receiver", {
        title: i18n("breez_tip.modal.receiver"),
        message: i18n("breez_tip.validation.receiver_too_long", { max: 200 }),
      });
    }

    if (/\s/.test(trimmed)) {
      addError("receiver", {
        title: i18n("breez_tip.modal.receiver"),
        message: i18n("breez_tip.validation.receiver_whitespace"),
      });
    }

    const looksLikeLightningAddress = trimmed.match(/\A[^@\s]+@[^@\s]+\.[^@\s]+\z/);
    const looksLikeLnurl = trimmed.toLowerCase().startsWith("lnurl");
    const looksLikeUrl = trimmed.match(/^https?:\/\//i);

    if (trimmed && !(looksLikeLightningAddress || looksLikeLnurl || looksLikeUrl)) {
      addError("receiver", {
        title: i18n("breez_tip.modal.receiver"),
        message: i18n("breez_tip.validation.receiver_invalid"),
      });
    }
  }

  /**
   * Updates the receiver state when the input changes.
   *
   * @param {string} value
   */
  @action
  updateReceiver(value) {
    this.receiver = value;
    this.saved = false;
  }

  /**
   * Persists the receiver using the plugin endpoint.
   *
   * @param {{ receiver: string }} data
   */
  @action
  async save(data) {
    this.saving = true;
    this.saved = false;

    try {
      const receiver = (data.receiver || "").trim();
      await ajax("/breez-tip/receiver", {
        type: "PUT",
        data: { receiver },
      });

      this.receiver = receiver;
      this.saved = true;

      if (this.currentUser) {
        this.currentUser.set("breez_tip_receiver", receiver);
        this.currentUser.set("custom_fields", {
          ...(this.currentUser.custom_fields || {}),
          [RECEIVER_CUSTOM_FIELD]: receiver,
        });
      }
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.saving = false;
    }
  }

  <template>
    <div class="breez-tip-preferences">
      <h3>{{i18n "breez_tip.preferences.title"}}</h3>
      <p class="breez-tip-preferences__copy">
        {{i18n "breez_tip.preferences.description"}}
      </p>

      <Form
        @data={{this.formData}}
        @onSubmit={{this.save}}
        @validate={{this.validate}}
        as |form|
      >
        <form.Field
          @name="receiver"
          @title={{i18n "breez_tip.preferences.receiver_label"}}
          as |field|
        >
          <field.Input
            @type="text"
            @value={{this.receiver}}
            @onChange={{withEventValue this.updateReceiver}}
            @placeholder="satoshi@example.com"
          />
        </form.Field>

        <form.Actions>
          <form.Submit
            @label={{i18n (if this.saving "breez_tip.preferences.saving" "breez_tip.preferences.save")}}
            @isLoading={{this.saving}}
          />
          {{#if this.saved}}
            <span class="breez-tip-preferences__saved">
              {{i18n "breez_tip.preferences.saved"}}
            </span>
          {{/if}}
        </form.Actions>
      </Form>
    </div>
  </template>
}
