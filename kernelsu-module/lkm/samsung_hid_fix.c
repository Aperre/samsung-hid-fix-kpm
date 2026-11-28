// SPDX-License-Identifier: GPL-2.0-only
/*
 * Samsung HID Fix — native ARM64 kprobe LKM (no KPM).
 *
 * Suppresses Samsung's usb_f_ss_mon_gadget callbacks that cause freezes when
 * a USB HID configfs gadget is connected to a PC:
 *   - usb_reset_notify()
 *   - make_suspend_current_event()
 *
 * Only core GKI KMI symbols (module_layout, _printk/printk, register_kprobe,
 * unregister_kprobe) are imported so a DDK-built module loads cleanly across
 * stock Samsung GKI and GKI-compatible custom kernels without pulling or
 * compiling a full device kernel tree.
 */

#include <linux/errno.h>
#include <linux/kernel.h>
#include <linux/kprobes.h>
#include <linux/module.h>
#include <linux/printk.h>
#include <linux/ptrace.h>

#if !defined(CONFIG_KPROBES)
#error "samsung_hid_fix requires CONFIG_KPROBES"
#endif

#if !defined(CONFIG_MODULES)
#error "samsung_hid_fix requires CONFIG_MODULES"
#endif

#if !defined(CONFIG_ARM64)
#error "samsung_hid_fix supports ARM64 kernels only"
#endif

#define HID_FIX_TAG "samsung_hid_fix: "

struct hid_fix_target {
	const char *name;
	struct kprobe kp;
	bool active;
};

static int skip_target_function(struct kprobe *p, struct pt_regs *regs)
{
	(void)p;

	/*
	 * At function entry (offset 0), neither the stack frame nor the
	 * shadow call stack (x18) has been modified yet. Clear BTYPE in case
	 * the target was entered via an indirect call (BLR) under kernel BTI,
	 * set return value x0 = 0, and redirect PC to the caller's LR (x30).
	 * Returning 1 tells arm64 kprobes to skip single-stepping and resume
	 * directly at the updated PC.
	 */
	regs->regs[0] = 0;
	instruction_pointer_set(regs, regs->regs[30]);
#ifdef PSR_BTYPE_MASK
	regs->pstate &= ~PSR_BTYPE_MASK;
#endif
	return 1;
}

static struct hid_fix_target targets[] = {
	{ .name = "usb_reset_notify" },
	{ .name = "make_suspend_current_event" },
};

static int __init samsung_hid_fix_init(void)
{
	size_t i;
	int hooked = 0;
	int last_err = -ENOENT;

	for (i = 0; i < ARRAY_SIZE(targets); i++) {
		int ret;

		targets[i].kp.symbol_name = targets[i].name;
		targets[i].kp.pre_handler = skip_target_function;

		ret = register_kprobe(&targets[i].kp);
		if (ret) {
			pr_warn(HID_FIX_TAG "could not hook %s (err %d)\n",
				targets[i].name, ret);
			last_err = ret;
			continue;
		}

		targets[i].active = true;
		hooked++;
		pr_info(HID_FIX_TAG "hooked %s at %px\n",
			targets[i].name, targets[i].kp.addr);
	}

	if (!hooked) {
		pr_err(HID_FIX_TAG "no target symbols hooked; refusing to stay loaded\n");
		return last_err;
	}

	pr_info(HID_FIX_TAG "active (%d/%zu hooks installed)\n",
		hooked, ARRAY_SIZE(targets));
	return 0;
}

static void __exit samsung_hid_fix_exit(void)
{
	size_t i;

	for (i = 0; i < ARRAY_SIZE(targets); i++) {
		if (!targets[i].active)
			continue;
		unregister_kprobe(&targets[i].kp);
		targets[i].active = false;
		pr_info(HID_FIX_TAG "unhooked %s\n", targets[i].name);
	}
}

module_init(samsung_hid_fix_init);
module_exit(samsung_hid_fix_exit);

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Ape");
MODULE_DESCRIPTION("Suppress Samsung ss_mon reset/suspend callbacks via ARM64 kprobes");
MODULE_VERSION("0.2.0");
