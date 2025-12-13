/**
 * ==============================================
 *  LibReDE : Library for Resource Demand Estimation
 * ==============================================
 *
 * (c) Copyright 2013-2018, by Simon Spinner, Johannes Grohmann
 *  and Contributors.
 *
 * Project Info:   http://www.descartes-research.net/
 *
 * All rights reserved. This software is made available under the terms of the
 * Eclipse Public License (EPL) v1.0 as published by the Eclipse Foundation
 * http://www.eclipse.org/legal/epl-v10.html
 *
 * This software is distributed in the hope that it will be useful, but
 * WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
 * or FITNESS FOR A PARTICULAR PURPOSE. See the Eclipse Public License (EPL)
 * for more details.
 *
 * You should have received a copy of the Eclipse Public License (EPL)
 * along with this software; if not visit http://www.eclipse.org or write to
 * Eclipse Foundation, Inc., 308 SW First Avenue, Suite 110, Portland, 97204 USA
 * Email: license (at) eclipse.org
 *
 * [Java is a trademark or registered trademark of Sun Microsystems, Inc.
 * in the United States and other countries.]
 */
package tools.descartes.librede.ipopt.java;

import java.io.File;

import org.eclipse.core.runtime.FileLocator;
import org.eclipse.core.runtime.Platform;
import org.osgi.framework.BundleActivator;
import org.osgi.framework.BundleContext;

import com.sun.jna.NativeLibrary;

public class IpoptActivator implements BundleActivator {

	private static BundleContext context;

	static BundleContext getContext() {
		return context;
	}

	/*
	 * (non-Javadoc)
	 * 
	 * @see
	 * org.osgi.framework.BundleActivator#start(org.osgi.framework.BundleContext)
	 */
	public void start(BundleContext bundleContext) throws Exception {
		IpoptActivator.context = bundleContext;

		try {
			// Add base location of plugin to the native library search path
			// of JNA so that it can find the library (do this BEFORE loading)
			// Handle macOS architecture mapping: Platform.getOSArch() may return different values
			String osArch = Platform.getOSArch();
			String os = Platform.getOS();
			
			// Map Eclipse Platform architecture names to directory names
			// macOS ARM64: Platform may return "aarch64", "arm64", or other variants
			if (Platform.OS_MACOSX.equals(os)) {
				// Check for ARM64/Apple Silicon variants
				if (osArch.equals("aarch64") || osArch.equals("arm64") || 
				    osArch.toLowerCase().contains("arm") || osArch.toLowerCase().contains("aarch")) {
					osArch = "aarch64"; // Use directory name
				} else if (osArch.equals(Platform.ARCH_X86_64) || osArch.equals("x86_64") || osArch.equals("amd64")) {
					osArch = "x86_64"; // Use directory name
				}
			}
			
			String libraryPath = "/os/" + os + "/" + osArch;
			java.net.URL libraryUrl = context.getBundle().getEntry(libraryPath);
			
			if (libraryUrl == null) {
				// Try fallback: check if aarch64 directory exists (for macOS ARM64)
				if (Platform.OS_MACOSX.equals(os) && (osArch.contains("arm") || osArch.contains("aarch"))) {
					libraryPath = "/os/" + os + "/aarch64";
					libraryUrl = context.getBundle().getEntry(libraryPath);
				}
			}
			
			if (libraryUrl == null) {
				throw new Exception("Native library directory not found: " + libraryPath + 
					" (OS: " + os + ", Arch: " + Platform.getOSArch() + ")");
			}
			
			String pluginBasePath = new File(FileLocator.toFileURL(libraryUrl).getFile()).getAbsolutePath();
			NativeLibrary.addSearchPath("IpOpt", pluginBasePath);
			
			System.out.println("IpOpt: Native library path set to: " + pluginBasePath);

			if (Platform.getOS().equals(Platform.OS_WIN32)) {
				// Workaround: On windows the plugin contains all dependent libraries.
				// However, java cannot find them automatically. Therefore we have to load
				// them manually.
				System.loadLibrary("libwinpthread-1");
				if (Platform.getOSArch().equals(Platform.ARCH_X86)) {
					System.loadLibrary("libgcc_s_dw2-1");
				} else {
					System.loadLibrary("libgcc_s_seh-1");
				}
				System.loadLibrary("libstdc++-6");
				System.loadLibrary("libquadmath-0");
				System.loadLibrary("libgfortran-3");
			}
			// Check that native library part is available
			// Native libraries are optional - if not found, IpOpt features won't work but
			// app will continue
			System.loadLibrary("IpOpt");
		} catch (UnsatisfiedLinkError e) {
			// Native library not found - this is OK, IpOpt features will be unavailable
			System.err.println(
					"Warning: IpOpt native library not found. IpOpt-based optimization features will be unavailable.");
			System.err.println(
					"Library should be at: os/" + Platform.getOS() + "/" + Platform.getOSArch() + "/libIpOpt." +
							(Platform.getOS().equals(Platform.OS_WIN32) ? "dll"
									: Platform.getOS().equals(Platform.OS_MACOSX) ? "dylib" : "so"));
		} catch (Exception e) {
			// Other errors loading library - log but don't fail bundle activation
			System.err.println("Warning: Could not load IpOpt native library: " + e.getMessage());
		}
	}

	/*
	 * (non-Javadoc)
	 * 
	 * @see
	 * org.osgi.framework.BundleActivator#stop(org.osgi.framework.BundleContext)
	 */
	public void stop(BundleContext bundleContext) throws Exception {
		IpoptActivator.context = null;
	}

}
