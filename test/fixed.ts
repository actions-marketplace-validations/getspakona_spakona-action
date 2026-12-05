import Stripe from 'stripe';

const stripe = new Stripe(process.env.STRIPE_SECRET_KEY ?? '');

export async function renewalDate(subscriptionId: string): Promise<number> {
  // Basil (2025-03-31) moved current_period_end from the subscription to its items.
  const subscription = await stripe.subscriptions.retrieve(subscriptionId);
  return subscription.items.data[0].current_period_end;
}
