import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DButton from "discourse/components/d-button";
import { i18n } from "discourse-i18n";
import BreezTipModal from "./breez-tip-modal";

/**
 * Post menu button that opens the Breez tipping modal.
 */
export default class BreezTipButton extends Component {
  static shouldRender({ post }) {
    const currentUser = post?.get?.("currentUser") || null;
    const hasReceiver = Boolean(post?.breez_tip_receiver);
    const isSelf = currentUser && currentUser.id === post?.user_id;

    return hasReceiver && !isSelf;
  }

  @service modal;

  /**
   * Opens the Breez tipping modal for the current post.
   *
   * @action
   */
  @action
  openModal() {
    this.modal.show(BreezTipModal, {
      model: {
        post: this.args.post,
        receiver: this.args.post.breez_tip_receiver,
      },
    });
  }

  <template>
    <DButton
      class="post-action-menu__breez-tip breez-tip"
      ...attributes
      @action={{this.openModal}}
      @icon="hand-holding-dollar"
      @label={{if @showLabel (i18n "breez_tip.button")}}
      @title="breez_tip.button"
    />
  </template>
}
