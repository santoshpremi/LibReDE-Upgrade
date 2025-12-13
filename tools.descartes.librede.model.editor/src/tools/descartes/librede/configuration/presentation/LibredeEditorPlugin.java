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
/**
 */
package tools.descartes.librede.configuration.presentation;

import org.eclipse.emf.common.EMFPlugin;
import org.eclipse.emf.common.ui.EclipseUIPlugin;
import org.eclipse.emf.common.util.ResourceLocator;
import org.osgi.framework.BundleContext;

import tools.descartes.librede.Librede;
import tools.descartes.librede.bayesplusplus.BayesLibrary;
// DML connector is optional - loaded via reflection if available
// import tools.descartes.librede.connector.dml.DmlLibrary;
import tools.descartes.librede.ipopt.java.IpoptLibrary;
import tools.descartes.librede.nnls.NNLSLibrary;

/**
 * This is the central singleton for the Librede editor plugin.
 * <!-- begin-user-doc -->
 * <!-- end-user-doc -->
 * 
 * @generated
 */
public final class LibredeEditorPlugin extends EMFPlugin {

	public static final String ID = "tools.descartes.librede.model.editor";

	/**
	 * Keep track of the singleton.
	 * <!-- begin-user-doc -->
	 * <!-- end-user-doc -->
	 * 
	 * @generated
	 */
	public static final LibredeEditorPlugin INSTANCE = new LibredeEditorPlugin();

	/**
	 * Keep track of the singleton.
	 * <!-- begin-user-doc -->
	 * <!-- end-user-doc -->
	 * 
	 * @generated
	 */
	private static Implementation plugin;

	/**
	 * Create the instance.
	 * <!-- begin-user-doc -->
	 * <!-- end-user-doc -->
	 * 
	 * @generated
	 */
	public LibredeEditorPlugin() {
		super(new ResourceLocator[] {
		});
	}

	/**
	 * Returns the singleton instance of the Eclipse plugin.
	 * <!-- begin-user-doc -->
	 * <!-- end-user-doc -->
	 * 
	 * @return the singleton instance.
	 * @generated
	 */
	@Override
	public ResourceLocator getPluginResourceLocator() {
		return plugin;
	}

	/**
	 * Returns the singleton instance of the Eclipse plugin.
	 * <!-- begin-user-doc -->
	 * <!-- end-user-doc -->
	 * 
	 * @return the singleton instance.
	 * @generated
	 */
	public static Implementation getPlugin() {
		return plugin;
	}

	/**
	 * The actual implementation of the Eclipse <b>Plugin</b>.
	 * <!-- begin-user-doc -->
	 * <!-- end-user-doc -->
	 * 
	 * @generated
	 */
	public static class Implementation extends EclipseUIPlugin {
		/**
		 * Creates an instance.
		 * <!-- begin-user-doc -->
		 * <!-- end-user-doc -->
		 * 
		 * @generated
		 */
		public Implementation() {
			super();

			// Remember the static instance.
			//
			plugin = this;
		}

		@Override
		public void start(BundleContext context) throws Exception {
			super.start(context);
			Librede.initLogging();
			Librede.init();
			try {
				NNLSLibrary.init();
			} catch (UnsatisfiedLinkError | NoClassDefFoundError e) {
				// Native library not available - this is OK, NNLS-based approaches will be
				// unavailable
				System.err.println("Warning: Failed to initialize NNLSLibrary: " + e.getMessage()
						+ ". NNLS-based approaches will be unavailable.");
			}
			try {
				IpoptLibrary.init();
			} catch (UnsatisfiedLinkError | NoClassDefFoundError e) {
				// Native library not available - this is OK, IPOPT-based approaches will be
				// unavailable
				System.err.println("Warning: Failed to initialize IpoptLibrary: " + e.getMessage()
						+ ". IPOPT-based approaches will be unavailable.");
			}
			try {
				BayesLibrary.init();
			} catch (UnsatisfiedLinkError | NoClassDefFoundError e) {
				// Native library not available - this is OK, Bayes++-based approaches will be
				// unavailable
				System.err.println("Warning: Failed to initialize BayesLibrary: " + e.getMessage()
						+ ". Bayes++-based approaches will be unavailable.");
			}

			try {
				// DML connector is optional - load via reflection if available
				Class<?> dmlLibraryClass = Class.forName("tools.descartes.librede.connector.dml.DmlLibrary");
				java.lang.reflect.Method initMethod = dmlLibraryClass.getMethod("init");
				initMethod.invoke(null);
			} catch (Exception er) {
				// Ignore if DML connector is not available
			}
		}
	}

}
