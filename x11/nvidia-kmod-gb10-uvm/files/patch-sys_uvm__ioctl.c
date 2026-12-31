--- sys/uvm_ioctl.c.orig
+++ sys/uvm_ioctl.c
@@ -368,7 +368,7 @@ uvm_h_free(struct uvm_fd *fd, struct uvm_va_space *vas, void *params, struct thr
 	UVM_FREE_PARAMS *p = params;
 
 	(void)fd; (void)td;
-	return (uvm_vas_free(vas, p->base, p->length));
+	return (uvm_vas_free(vas, p->base));
 }
 
 static NV_STATUS
